# Amazon DocumentDB (MongoDB-compatible) in the private data subnets.
# Only the backend's security group can reach port 27017. TLS is enforced,
# storage is KMS-encrypted, and the full connection string lives in Secrets Manager.

resource "aws_kms_key" "this" {
  description             = "${var.name} DocumentDB storage and secret"
  deletion_window_in_days = 7
  enable_key_rotation     = true
  tags                    = var.tags
}

resource "aws_kms_alias" "this" {
  name          = "alias/${var.name}-docdb"
  target_key_id = aws_kms_key.this.key_id
}

resource "aws_docdb_subnet_group" "this" {
  name       = "${var.name}-docdb"
  subnet_ids = var.subnet_ids
  tags       = var.tags
}

resource "aws_security_group" "this" {
  name        = "${var.name}-docdb"
  description = "DocumentDB, reachable only from allowed security groups"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name}-docdb" })
}

resource "aws_vpc_security_group_ingress_rule" "from_clients" {
  for_each = toset(var.allowed_security_group_ids)

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = each.value
  from_port                    = 27017
  to_port                      = 27017
  ip_protocol                  = "tcp"
  description                  = "MongoDB wire protocol"
}

resource "aws_docdb_cluster_parameter_group" "this" {
  name   = "${var.name}-docdb"
  family = var.parameter_group_family

  parameter {
    name  = "tls"
    value = "enabled"
  }

  parameter {
    name  = "audit_logs"
    value = "enabled"
  }

  parameter {
    name  = "profiler"
    value = "enabled"
  }

  parameter {
    name  = "profiler_threshold_ms"
    value = "200"
  }

  tags = var.tags
}

resource "random_password" "master" {
  length  = 32
  special = false # keeps the connection string free of characters that need URL encoding
}

resource "aws_docdb_cluster" "this" {
  cluster_identifier              = "${var.name}-docdb"
  engine                          = "docdb"
  engine_version                  = var.engine_version
  master_username                 = var.master_username
  master_password                 = random_password.master.result
  db_subnet_group_name            = aws_docdb_subnet_group.this.name
  db_cluster_parameter_group_name = aws_docdb_cluster_parameter_group.this.name
  vpc_security_group_ids          = [aws_security_group.this.id]
  port                            = 27017

  storage_encrypted = true
  kms_key_id        = aws_kms_key.this.arn

  backup_retention_period      = var.backup_retention_days
  preferred_backup_window      = "19:00-20:00"         # 00:30-01:30 IST
  preferred_maintenance_window = "sun:20:30-sun:21:30" # Monday 02:00-03:00 IST

  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = !var.deletion_protection
  final_snapshot_identifier = var.deletion_protection ? "${var.name}-docdb-final" : null

  enabled_cloudwatch_logs_exports = ["audit", "profiler"]
  apply_immediately               = var.apply_immediately

  tags = merge(var.tags, { Backup = "true" })
}

resource "aws_docdb_cluster_instance" "this" {
  count = var.instance_count

  identifier                 = "${var.name}-docdb-${count.index + 1}"
  cluster_identifier         = aws_docdb_cluster.this.id
  instance_class             = var.instance_class
  auto_minor_version_upgrade = true
  ca_cert_identifier         = "rds-ca-rsa2048-g1"
  apply_immediately          = var.apply_immediately

  tags = var.tags
}

# ---------------------------------------------------------------- connection secret

resource "aws_secretsmanager_secret" "connection" {
  name                    = "${var.name}/docdb/connection"
  description             = "DocumentDB connection details for ${var.name}"
  kms_key_id              = aws_kms_key.this.arn
  recovery_window_in_days = var.deletion_protection ? 30 : 0
  tags                    = var.tags
}

resource "aws_secretsmanager_secret_version" "connection" {
  secret_id = aws_secretsmanager_secret.connection.id

  secret_string = jsonencode({
    username = var.master_username
    password = random_password.master.result
    host     = aws_docdb_cluster.this.endpoint
    port     = 27017
    database = var.database_name
    MONGODB_URI = format(
      "mongodb://%s:%s@%s:27017/%s?tls=true&tlsCAFile=%s&replicaSet=rs0&readPreference=secondaryPreferred&retryWrites=false",
      var.master_username,
      random_password.master.result,
      aws_docdb_cluster.this.endpoint,
      var.database_name,
      var.tls_ca_file_path,
    )
  })
}
