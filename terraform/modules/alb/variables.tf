variable "name" {
  type = string
}

variable "account_id" {
  description = "AWS account id, used to make the log bucket name unique."
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "vpc_cidr_block" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "allowed_cidrs" {
  description = "CIDRs allowed to reach the ALB."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "certificate_arn" {
  description = "ACM certificate ARN. Empty means HTTP only."
  type        = string
  default     = ""
}

variable "services" {
  description = "Target groups keyed by service. A service with path_patterns gets a listener rule; the default service gets everything else."
  type = map(object({
    port              = number
    health_check_path = string
    path_patterns     = list(string)
    priority          = number
  }))
}

variable "default_service" {
  description = "Service that receives requests no rule matches."
  type        = string
  default     = "frontend"
}

variable "deletion_protection" {
  type    = bool
  default = false
}

variable "log_retention_days" {
  type    = number
  default = 30
}

variable "force_destroy_logs" {
  type    = bool
  default = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
