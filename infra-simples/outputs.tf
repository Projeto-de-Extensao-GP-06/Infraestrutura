# ------------------------------------------------------------------------------
# Outputs
# ------------------------------------------------------------------------------

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = aws_subnet.private[*].id
}

output "frontend_instance_id" {
  description = "ID of frontend EC2 instance"
  value       = aws_instance.frontend.id
}

output "frontend_public_ip" {
  description = "Public IP of frontend EC2 instance"
  value       = aws_instance.frontend.public_ip
}

output "backend_instance_id" {
  description = "ID of backend EC2 instance"
  value       = aws_instance.backend.id
}

output "backend_private_ip" {
  description = "Private IP of backend EC2 instance"
  value       = aws_instance.backend.private_ip
}

output "observability_instance_id" {
  description = "ID of observability EC2 instance (if enabled)"
  value       = var.enable_observability ? aws_instance.observability[0].id : null
}

output "observability_public_ip" {
  description = "Public IP of observability EC2 instance (if enabled)"
  value       = var.enable_observability ? aws_instance.observability[0].public_ip : null
}

output "ecr_frontend_repository_url" {
  description = "URL of the ECR repository for frontend"
  value       = aws_ecr_repository.frontend.repository_url
}

output "ecr_backend_repository_url" {
  description = "URL of the ECR repository for backend"
  value       = aws_ecr_repository.backend.repository_url
}

output "ecr_agent_repository_url" {
  description = "URL of the ECR repository for agent"
  value       = aws_ecr_repository.agent.repository_url
}

