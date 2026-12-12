# Wires the modules into one environment. envs/dev and envs/prod both call this
# module with different sizes, so the two environments cannot drift apart in shape.

data "aws_caller_identity" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  name = "${var.project}-${var.environment}"
  azs  = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  services = {
    frontend = {
      port              = 8080
      health_check_path = "/"
      path_patterns     = []
      priority          = 100
    }
    backend = {
      port              = 3000
      health_check_path = var.backend_health_check_path
      path_patterns     = ["/api", "/api/*"]
      priority          = 10
    }
  }
}

module "network" {
  source = "../modules/network"

  name               = local.name
  aws_region         = var.aws_region
  cidr_block         = var.vpc_cidr
  azs                = local.azs
  single_nat_gateway = var.single_nat_gateway
}

module "ecr" {
  source = "../modules/ecr"

  name         = local.name
  repositories = keys(local.services)
  force_delete = var.environment != "prod"
}

module "alb" {
  source = "../modules/alb"

  name                = local.name
  account_id          = data.aws_caller_identity.current.account_id
  vpc_id              = module.network.vpc_id
  vpc_cidr_block      = module.network.vpc_cidr_block
  public_subnet_ids   = module.network.public_subnet_ids
  certificate_arn     = var.certificate_arn
  services            = local.services
  default_service     = "frontend"
  deletion_protection = var.environment == "prod"
  force_destroy_logs  = var.environment != "prod"
}

module "ecs_cluster" {
  source = "../modules/ecs-cluster"

  name               = local.name
  container_insights = "enabled"
}

# Security group for anything allowed to talk to the database. Kept outside the
# backend module so the database and the backend don't depend on each other.
resource "aws_security_group" "db_clients" {
  name        = "${local.name}-db-clients"
  description = "Members may connect to DocumentDB"
  vpc_id      = module.network.vpc_id
  tags        = { Name = "${local.name}-db-clients" }
}

resource "aws_vpc_security_group_egress_rule" "db_clients" {
  security_group_id = aws_security_group.db_clients.id
  cidr_ipv4         = module.network.vpc_cidr_block
  from_port         = 27017
  to_port           = 27017
  ip_protocol       = "tcp"
  description       = "DocumentDB"
}

module "documentdb" {
  source = "../modules/documentdb"

  name                       = local.name
  vpc_id                     = module.network.vpc_id
  subnet_ids                 = module.network.data_subnet_ids
  allowed_security_group_ids = [aws_security_group.db_clients.id]
  instance_class             = var.docdb_instance_class
  instance_count             = var.docdb_instance_count
  database_name              = var.database_name
  backup_retention_days      = var.docdb_backup_retention_days
  deletion_protection        = var.environment == "prod"
  apply_immediately          = var.environment != "prod"
}

module "frontend" {
  source = "../modules/ecs-service"

  name                  = local.name
  service_name          = "frontend"
  aws_region            = var.aws_region
  cluster_name          = module.ecs_cluster.cluster_name
  vpc_id                = module.network.vpc_id
  subnet_ids            = module.network.app_subnet_ids
  alb_security_group_id = module.alb.security_group_id
  target_group_arn      = module.alb.target_group_arns["frontend"]
  image_repository_url  = module.ecr.repository_urls["frontend"]
  image_tag             = var.frontend_image_tag
  container_port        = local.services.frontend.port
  cpu                   = var.frontend.cpu
  memory                = var.frontend.memory
  min_count             = var.frontend.min_count
  max_count             = var.frontend.max_count
  use_spot              = var.use_fargate_spot
  log_retention_days    = var.log_retention_days

  environment = var.frontend_environment
}

module "backend" {
  source = "../modules/ecs-service"

  name                     = local.name
  service_name             = "backend"
  aws_region               = var.aws_region
  cluster_name             = module.ecs_cluster.cluster_name
  vpc_id                   = module.network.vpc_id
  subnet_ids               = module.network.app_subnet_ids
  alb_security_group_id    = module.alb.security_group_id
  extra_security_group_ids = [aws_security_group.db_clients.id]
  target_group_arn         = module.alb.target_group_arns["backend"]
  image_repository_url     = module.ecr.repository_urls["backend"]
  image_tag                = var.backend_image_tag
  container_port           = local.services.backend.port
  cpu                      = var.backend.cpu
  memory                   = var.backend.memory
  min_count                = var.backend.min_count
  max_count                = var.backend.max_count
  use_spot                 = var.use_fargate_spot
  enable_execute_command   = var.environment != "prod"
  log_retention_days       = var.log_retention_days

  environment = merge({
    NODE_ENV = var.environment == "prod" ? "production" : "development"
    PORT     = tostring(local.services.backend.port)
    APP_ENV  = var.environment
  }, var.backend_environment)

  secrets = {
    MONGODB_URI = "${module.documentdb.connection_secret_arn}:MONGODB_URI::"
  }
  secret_arns  = [module.documentdb.connection_secret_arn]
  kms_key_arns = [module.documentdb.kms_key_arn]
}

module "monitoring" {
  source = "../modules/monitoring"

  name                      = local.name
  aws_region                = var.aws_region
  alert_emails              = var.alert_emails
  alb_arn_suffix            = module.alb.alb_arn_suffix
  target_group_arn_suffixes = module.alb.target_group_arn_suffixes
  ecs_cluster_name          = module.ecs_cluster.cluster_name
  ecs_service_names         = [module.frontend.service_name, module.backend.service_name]
  docdb_cluster_id          = module.documentdb.cluster_id
}

module "backup" {
  source = "../modules/backup"

  name                   = local.name
  environment            = var.environment
  resource_arns          = [module.documentdb.cluster_arn]
  daily_retention_days   = var.backup_daily_retention_days
  monthly_retention_days = var.backup_monthly_retention_days
  force_destroy          = var.environment != "prod"
}
