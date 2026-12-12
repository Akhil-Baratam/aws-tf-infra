# Dev: smallest sizes, one NAT gateway, Fargate Spot, one DocumentDB instance.
project    = "platform"
aws_region = "ap-south-1"

vpc_cidr           = "10.10.0.0/16"
az_count           = 2
single_nat_gateway = true
use_fargate_spot   = true

# certificate_arn = "arn:aws:acm:ap-south-1:<account>:certificate/<id>"

frontend = { cpu = 256, memory = 512, min_count = 1, max_count = 2 }
backend  = { cpu = 256, memory = 512, min_count = 1, max_count = 2 }

docdb_instance_class        = "db.t4g.medium"
docdb_instance_count        = 1
docdb_backup_retention_days = 1

backup_daily_retention_days   = 7
backup_monthly_retention_days = 30
log_retention_days            = 14

alert_emails = []
