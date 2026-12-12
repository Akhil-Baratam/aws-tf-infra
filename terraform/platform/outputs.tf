output "app_url" {
  description = "Where the app is served."
  value       = "${var.certificate_arn == "" ? "http" : "https"}://${module.alb.alb_dns_name}"
}

output "alb_dns_name" {
  value = module.alb.alb_dns_name
}

output "alb_zone_id" {
  description = "For a Route 53 alias record."
  value       = module.alb.alb_zone_id
}

output "ecr_repository_urls" {
  value = module.ecr.repository_urls
}

output "ecs_cluster_name" {
  value = module.ecs_cluster.cluster_name
}

output "ecs_services" {
  description = "Service name -> task definition family. CI uses these to deploy."
  value = {
    frontend = module.frontend.task_definition_family
    backend  = module.backend.task_definition_family
  }
}

output "docdb_endpoint" {
  value = module.documentdb.endpoint
}

output "docdb_connection_secret_arn" {
  value = module.documentdb.connection_secret_arn
}

output "alerts_topic_arn" {
  value = module.monitoring.sns_topic_arn
}

output "dashboard_name" {
  value = module.monitoring.dashboard_name
}

output "vpc_id" {
  value = module.network.vpc_id
}
