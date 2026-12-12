variable "project" {
  description = "Must match project in envs/*/terraform.tfvars."
  type        = string
  default     = "platform"
}

variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "github_owner" {
  type    = string
  default = "Akhil-Baratam"
}

variable "github_repo" {
  type    = string
  default = "aws-tf-infra"
}
