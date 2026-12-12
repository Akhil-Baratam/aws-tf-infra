output "app_url" {
  value = module.platform.app_url
}

output "alb_dns_name" {
  value = module.platform.alb_dns_name
}

output "ecr_repository_urls" {
  value = module.platform.ecr_repository_urls
}

output "ecs_cluster_name" {
  value = module.platform.ecs_cluster_name
}

output "ecs_services" {
  value = module.platform.ecs_services
}

output "docdb_endpoint" {
  value = module.platform.docdb_endpoint
}

output "docdb_connection_secret_arn" {
  value = module.platform.docdb_connection_secret_arn
}

output "alerts_topic_arn" {
  value = module.platform.alerts_topic_arn
}

output "dashboard_name" {
  value = module.platform.dashboard_name
}
