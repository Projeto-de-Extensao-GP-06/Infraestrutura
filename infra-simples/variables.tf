# ------------------------------------------------------------------------------
# Variables for Simplified SGPJ Infrastructure
# ------------------------------------------------------------------------------

variable "region" {
  description = "AWS Region"
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name prefix for resources"
  default     = "sgpj"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
  validation {
    condition     = length(var.public_subnet_cidrs) >= 2
    error_message = "An Application Load Balancer requires public subnets in at least two Availability Zones."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.11.0/24"]
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "Configure at least two Availability Zones for the public Application Load Balancer."
  }
  validation {
    condition     = length(var.public_subnet_cidrs) == length(var.availability_zones)
    error_message = "Set exactly one public subnet CIDR for each configured Availability Zone."
  }
  validation {
    condition     = length(var.private_subnet_cidrs) == length(var.availability_zones)
    error_message = "Set exactly one private subnet CIDR for each configured Availability Zone."
  }
}

variable "instance_type" {
  description = "EC2 instance type for application servers"
  default     = "t3.small"
}

variable "backend_instance_type" {
  description = "EC2 instance type for backend servers"
  default     = "t3.medium"
}

variable "db_instance_type" {
  description = "EC2 instance type for database server"
  default     = "t3.medium"
}

variable "key_name" {
  description = "Optional EC2 key pair; administration should use SSM Session Manager"
  type        = string
  default     = null
}

variable "app_secrets_arn" {
  description = "ARN of a Secrets Manager JSON secret used by Java and Agent-Backend. Empty provisions hosts without starting the application containers."
  type        = string
  default     = ""
  validation {
    condition     = var.app_secrets_arn == "" || can(regex("^arn:aws[a-zA-Z-]*:secretsmanager:[a-z0-9-]+:[0-9]{12}:secret:[A-Za-z0-9/_+=.@-]+$", var.app_secrets_arn))
    error_message = "app_secrets_arn must be empty or a valid Secrets Manager ARN."
  }
}

variable "acm_certificate_arn" {
  description = "ACM certificate ARN for HTTPS on the public Application Load Balancer. Empty configures HTTP only."
  type        = string
  default     = ""
}

variable "frontend_instance_count" {
  description = "Number of frontend EC2 instances behind the Application Load Balancer."
  type        = number
  default     = 2
  validation {
    condition     = var.frontend_instance_count >= 1 && floor(var.frontend_instance_count) == var.frontend_instance_count
    error_message = "frontend_instance_count must be a positive whole number."
  }
}

variable "admin_cidr" {
  description = "Trusted IPv4 CIDR allowed to access Grafana when observability is enabled."
  type        = string
  default     = "127.0.0.1/32"
}

variable "ami_id" {
  description = "Optional AMI ID for EC2 instances. If empty, uses the latest Ubuntu 20.04 LTS AMI for the configured region."
  type        = string
  default     = ""
}

variable "enable_observability" {
  description = "Enable observability stack (Grafana, Prometheus, Loki)"
  type        = bool
  default     = false
}

variable "observability_instance_type" {
  description = "EC2 instance type for observability"
  default     = "t3.medium"
}

variable "db_username" {
  description = "Database username"
  default     = "admin"
}

variable "db_name" {
  description = "Database name"
  default     = "sgpj"
}

variable "existing_instance_profile_name" {
  description = "Existing IAM instance profile name (e.g. LabInstanceProfile on AWS Academy). If empty, Terraform creates dedicated IAM roles and instance profiles."
  type        = string
  default     = "LabInstanceProfile"
}

variable "app_secrets" {
  description = "Map of application secrets stored in AWS Secrets Manager when app_secrets_arn is empty."
  type        = map(string)
  sensitive   = true
  default     = {}
}
