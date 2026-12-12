variable "project" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "az_count" {
  type = number
}

variable "single_nat_gateway" {
  type = bool
}

variable "use_fargate_spot" {
  type = bool
}

variable "certificate_arn" {
  type    = string
  default = ""
}

variable "frontend" {
  type = object({
    cpu       = number
    memory    = number
    min_count = number
    max_count = number
  })
}

variable "backend" {
  type = object({
    cpu       = number
    memory    = number
    min_count = number
    max_count = number
  })
}

variable "frontend_image_tag" {
  type    = string
  default = "initial"
}

variable "backend_image_tag" {
  type    = string
  default = "initial"
}

variable "frontend_environment" {
  type    = map(string)
  default = {}
}

variable "backend_environment" {
  type    = map(string)
  default = {}
}

variable "backend_health_check_path" {
  type    = string
  default = "/api/health"
}

variable "database_name" {
  type    = string
  default = "app"
}

variable "docdb_instance_class" {
  type = string
}

variable "docdb_instance_count" {
  type = number
}

variable "docdb_backup_retention_days" {
  type = number
}

variable "backup_daily_retention_days" {
  type = number
}

variable "backup_monthly_retention_days" {
  type = number
}

variable "log_retention_days" {
  type = number
}

variable "alert_emails" {
  type    = list(string)
  default = []
}
