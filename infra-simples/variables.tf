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
  default     = ["10.0.1.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.10.0/24"]
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
  default     = ["us-east-1a"]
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
  description = "AWS Key Pair name for SSH access"
  type        = string
}

variable "ami_id" {
  description = "AMI ID for EC2 instances (Ubuntu 20.04)"
  default     = "ami-0ec10929233384c7f"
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

variable "db_password" {
  description = "Database password"
  type        = string
  sensitive   = true
}

variable "db_name" {
  description = "Database name"
  default     = "sgpj"
}
