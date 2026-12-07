output "aws_region" {
  description = "AWS region used by this deployment"
  value       = var.aws_region
}

output "project_name" {
  description = "Student Registration project name"
  value       = var.project_name
}

output "environment" {
  description = "Deployment environment"
  value       = var.environment
}


output "api_endpoint" {
  description = "Student Registration HTTP API endpoint"
  value       = aws_apigatewayv2_api.students.api_endpoint
}
