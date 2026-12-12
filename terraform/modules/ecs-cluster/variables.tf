variable "name" {
  type = string
}

variable "container_insights" {
  description = "enabled, enhanced or disabled."
  type        = string
  default     = "enabled"
}

variable "tags" {
  type    = map(string)
  default = {}
}
