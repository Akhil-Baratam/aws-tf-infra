module "platform" {
  source = "../../platform"

  project     = var.project
  environment = "prod"
  aws_region  = var.aws_region

  vpc_cidr           = var.vpc_cidr
  az_count           = var.az_count
  single_nat_gateway = var.single_nat_gateway
  certificate_arn    = var.certificate_arn
  use_fargate_spot   = var.use_fargate_spot

  frontend                  = var.frontend
  backend                   = var.backend
  frontend_image_tag        = var.frontend_image_tag
  backend_image_tag         = var.backend_image_tag
  frontend_environment      = var.frontend_environment
  backend_environment       = var.backend_environment
  backend_health_check_path = var.backend_health_check_path

  database_name               = var.database_name
  docdb_instance_class        = var.docdb_instance_class
  docdb_instance_count        = var.docdb_instance_count
  docdb_backup_retention_days = var.docdb_backup_retention_days

  backup_daily_retention_days   = var.backup_daily_retention_days
  backup_monthly_retention_days = var.backup_monthly_retention_days
  log_retention_days            = var.log_retention_days
  alert_emails                  = var.alert_emails
}
