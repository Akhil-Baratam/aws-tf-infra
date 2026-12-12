variable "name" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "alert_emails" {
  description = "Email addresses subscribed to alerts. Each must confirm the AWS email."
  type        = list(string)
  default     = []
}

variable "alb_arn_suffix" {
  type = string
}

variable "target_group_arn_suffixes" {
  description = "Service name -> target group ARN suffix."
  type        = map(string)
}

variable "ecs_cluster_name" {
  type = string
}

variable "ecs_service_names" {
  type = list(string)
}

variable "docdb_cluster_id" {
  type = string
}

variable "alb_5xx_threshold" {
  type    = number
  default = 10
}

variable "target_5xx_threshold" {
  type    = number
  default = 10
}

variable "latency_p95_seconds" {
  type    = number
  default = 1.5
}

variable "ecs_cpu_threshold" {
  type    = number
  default = 85
}

variable "ecs_memory_threshold" {
  type    = number
  default = 85
}

variable "docdb_cpu_threshold" {
  type    = number
  default = 80
}

variable "docdb_min_freeable_memory_mb" {
  type    = number
  default = 256
}

variable "docdb_max_connections" {
  type    = number
  default = 400
}

variable "tags" {
  type    = map(string)
  default = {}
}
