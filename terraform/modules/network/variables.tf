variable "name" {
  description = "Name prefix for every resource, e.g. app-dev."
  type        = string
}

variable "aws_region" {
  description = "Region the VPC lives in (used for endpoint service names)."
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR. Must be a /16 so the /24 subnet math works."
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "Availability zones to spread subnets across (2 or 3)."
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2 && length(var.azs) <= 3
    error_message = "Use 2 or 3 availability zones."
  }
}

variable "single_nat_gateway" {
  description = "One shared NAT gateway (cheap, dev) instead of one per AZ (resilient, prod)."
  type        = bool
  default     = true
}

variable "flow_log_retention_days" {
  type    = number
  default = 30
}

variable "tags" {
  type    = map(string)
  default = {}
}
