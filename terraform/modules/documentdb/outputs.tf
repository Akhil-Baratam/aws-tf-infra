output "cluster_id" {
  value = aws_docdb_cluster.this.id
}

output "cluster_arn" {
  value = aws_docdb_cluster.this.arn
}

output "endpoint" {
  value = aws_docdb_cluster.this.endpoint
}

output "reader_endpoint" {
  value = aws_docdb_cluster.this.reader_endpoint
}

output "instance_ids" {
  value = aws_docdb_cluster_instance.this[*].identifier
}

output "security_group_id" {
  value = aws_security_group.this.id
}

output "connection_secret_arn" {
  value = aws_secretsmanager_secret.connection.arn
}

output "kms_key_arn" {
  value = aws_kms_key.this.arn
}
