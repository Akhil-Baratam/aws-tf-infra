# Prod: three AZs, a NAT gateway per AZ, on-demand Fargate, two DocumentDB
# instances so a replica can take over, longer retention everywhere.
project    = "platform"
aws_region = "ap-south-1"

vpc_cidr           = "10.20.0.0/16"
az_count           = 3
single_nat_gateway = false
use_fargate_spot   = false

# certificate_arn = "arn:aws:acm:ap-south-1:<account>:certificate/<id>"

frontend = { cpu = 512, memory = 1024, min_count = 2, max_count = 6 }
backend  = { cpu = 512, memory = 1024, min_count = 2, max_count = 8 }

docdb_instance_class        = "db.r6g.large"
docdb_instance_count        = 2
docdb_backup_retention_days = 14

backup_daily_retention_days   = 35
backup_monthly_retention_days = 365
log_retention_days            = 90

alert_emails = []
