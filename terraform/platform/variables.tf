variable "project" {
  description = "Short project name used in every resource name."
  type        = string
}

variable "environment" {
  description = "dev or prod."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "aws_region" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "az_count" {
  type    = number
  default = 2
}

variable "single_nat_gateway" {
  type    = bool
  default = true
}

variable "certificate_arn" {
  description = "ACM certificate for HTTPS. Leave empty to serve HTTP only."
  type        = string
  default     = ""
}

variable "use_fargate_spot" {
  type    = bool
  default = false
}

variable "frontend" {
  description = "Frontend task size and scaling."
  type = object({
    cpu       = number
    memory    = number
    min_count = number
    max_count = number
  })
}

variable "backend" {
  description = "Backend task size and scaling."
  type = object({
    cpu       = number
    memory    = number
    min_count = number
    max_count = number
  })
}

variable "frontend_image_tag" {
  description = "Image tag Terraform writes into the task definition. CI deploys newer tags."
  type        = string
  default     = "initial"
}

variable "backend_image_tag" {
  type    = string
  default = "initial"
}

variable "frontend_environment" {
  description = "Extra plain env vars for the frontend container."
  type        = map(string)
  default     = {}
}

variable "backend_environment" {
  description = "Extra plain env vars for the backend container. Put secrets in Secrets Manager, not here."
  type        = map(string)
  default     = {}
}

variable "backend_health_check_path" {
  description = "Path the ALB polls on the backend. The app must answer 200 here."
  type        = string
  default     = "/api/health"
}

variable "database_name" {
  type    = string
  default = "app"
}

variable "docdb_instance_class" {
  type    = string
  default = "db.t4g.medium"
}

variable "docdb_instance_count" {
  type    = number
  default = 1
}

variable "docdb_backup_retention_days" {
  type    = number
  default = 7
}

variable "backup_daily_retention_days" {
  type    = number
  default = 14
}

variable "backup_monthly_retention_days" {
  type    = number
  default = 365
}

variable "log_retention_days" {
  type    = number
  default = 30
}

variable "alert_emails" {
  type    = list(string)
  default = []
}
