variable "name" {
  description = "Environment prefix, e.g. app-dev."
  type        = string
}

variable "service_name" {
  description = "Service name, e.g. frontend or backend. Also the container name."
  type        = string
}

variable "aws_region" {
  type = string
}

variable "cluster_name" {
  description = "Cluster name. Taken from the capacity-provider association so services wait for it."
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Private app subnets the tasks run in."
  type        = list(string)
}

variable "alb_security_group_id" {
  type = string
}

variable "extra_security_group_ids" {
  type    = list(string)
  default = []
}

variable "target_group_arn" {
  type = string
}

variable "image_repository_url" {
  type = string
}

variable "image_tag" {
  description = "Tag Terraform puts in the task definition. CI deploys newer tags on top."
  type        = string
}

variable "container_port" {
  type = number
}

variable "cpu" {
  type    = number
  default = 256
}

variable "memory" {
  type    = number
  default = 512
}

variable "cpu_architecture" {
  description = "X86_64 or ARM64. Must match how CI builds the image."
  type        = string
  default     = "X86_64"
}

variable "min_count" {
  type    = number
  default = 1
}

variable "max_count" {
  type    = number
  default = 2
}

variable "cpu_target_percent" {
  type    = number
  default = 60
}

variable "memory_target_percent" {
  type    = number
  default = 75
}

variable "use_spot" {
  description = "Run on Fargate Spot (cheap, can be interrupted). Dev only."
  type        = bool
  default     = false
}

variable "environment" {
  description = "Plain environment variables for the container."
  type        = map(string)
  default     = {}
}

variable "secrets" {
  description = "Env var name -> Secrets Manager ARN (optionally with :json-key::)."
  type        = map(string)
  default     = {}
}

variable "secret_arns" {
  description = "Secret ARNs the execution role may read."
  type        = list(string)
  default     = []
}

variable "kms_key_arns" {
  description = "KMS keys that encrypt those secrets."
  type        = list(string)
  default     = []
}

variable "readonly_root_filesystem" {
  description = "Mount the root filesystem read-only (a writable /tmp is added)."
  type        = bool
  default     = false
}

variable "enable_execute_command" {
  description = "Allow aws ecs execute-command into running tasks."
  type        = bool
  default     = false
}

variable "health_check_grace_period" {
  type    = number
  default = 30
}

variable "log_retention_days" {
  type    = number
  default = 30
}

variable "tags" {
  type    = map(string)
  default = {}
}
