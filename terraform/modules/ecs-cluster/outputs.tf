output "cluster_id" {
  value = aws_ecs_cluster.this.id
}

output "cluster_name" {
  description = "Read from the capacity-provider association so anything using it waits until Fargate/Spot are attached."
  value       = aws_ecs_cluster_capacity_providers.this.cluster_name
}

output "cluster_arn" {
  value = aws_ecs_cluster.this.arn
}
