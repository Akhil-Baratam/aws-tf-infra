variable "name" {
  description = "Repository name prefix, e.g. app-dev. Repos become <name>/<service>."
  type        = string
}

variable "repositories" {
  description = "Service names that get a repository."
  type        = list(string)
  default     = ["frontend", "backend"]
}

variable "keep_last_images" {
  type    = number
  default = 30
}

variable "force_delete" {
  description = "Allow terraform destroy to delete repos that still hold images (dev only)."
  type        = bool
  default     = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
