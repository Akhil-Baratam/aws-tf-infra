variable "name" {
  type = string
}

variable "environment" {
  description = "Only resources tagged Environment=<this> are backed up."
  type        = string
}

variable "resource_arns" {
  description = "Resources to back up (the DocumentDB cluster ARN)."
  type        = list(string)
}

variable "daily_retention_days" {
  type    = number
  default = 14
}

variable "monthly_retention_days" {
  type    = number
  default = 365
}

variable "force_destroy" {
  description = "Let terraform destroy delete a vault that still holds recovery points (dev only)."
  type        = bool
  default     = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
