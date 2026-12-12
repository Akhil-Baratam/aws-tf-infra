variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Private data subnets."
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Security groups allowed to connect on 27017 (the backend)."
  type        = list(string)
}

variable "engine_version" {
  type    = string
  default = "5.0.0"
}

variable "parameter_group_family" {
  type    = string
  default = "docdb5.0"
}

variable "instance_class" {
  type    = string
  default = "db.t4g.medium"
}

variable "instance_count" {
  description = "1 for dev. 2 or more for prod so a replica can take over."
  type        = number
  default     = 1
}

variable "master_username" {
  type    = string
  default = "appadmin"
}

variable "database_name" {
  description = "Database name put in MONGODB_URI."
  type        = string
  default     = "app"
}

variable "tls_ca_file_path" {
  description = "Where the backend image keeps the AWS RDS/DocumentDB CA bundle."
  type        = string
  default     = "/etc/ssl/docdb/global-bundle.pem"
}

variable "backup_retention_days" {
  type    = number
  default = 7
}

variable "deletion_protection" {
  type    = bool
  default = false
}

variable "apply_immediately" {
  type    = bool
  default = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
