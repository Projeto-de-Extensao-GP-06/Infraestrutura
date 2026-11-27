variable "region" {
  description = "Regiao AWS"
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "CIDR da VPC"
  default     = "10.0.0.0/20"
}

# -- Subnets Publicas (App) --------------------------------------------------
variable "public_subnet_a_cidr" {
  description = "Subnet publica AZ-a"
  default     = "10.0.1.0/24"
}

variable "public_subnet_b_cidr" {
  description = "Subnet publica AZ-b"
  default     = "10.0.2.0/24"
}

variable "public_subnet_obs_cidr" {
  description = "Subnet publica para EC2 de observabilidade (AZ-c)"
  default     = "10.0.7.0/24"
}

# -- Subnets Privadas (Backend) ----------------------------------------------
variable "private_backend_a_cidr" {
  description = "Subnet privada backend AZ-a"
  default     = "10.0.3.0/24"
}

variable "private_backend_b_cidr" {
  description = "Subnet privada backend AZ-b"
  default     = "10.0.4.0/24"
}

# -- Subnets Privadas (Banco de Dados) --------------------------------------
variable "private_db_a_cidr" {
  description = "Subnet privada banco de dados AZ-a"
  default     = "10.0.5.0/24"
}

variable "private_db_b_cidr" {
  description = "Subnet privada banco de dados AZ-b (reservada, nao usada atualmente)"
  default     = "10.0.6.0/24"
}

# -- EC2 --------------------------------------------------------------------
variable "ami_id" {
  description = "AMI das instancias (Ubuntu 20.04)"
  default     = "ami-0ec10929233384c7f"
}

variable "instance_type" {
  description = "Tipo das instancias padrao (app, db, observabilidade)"
  default     = "t3.small"
}

variable "backend_instance_type" {
  description = "Tipo das instancias de backend (Spring Boot + RabbitMQ)"
  default     = "t3.medium"
}

variable "observability_instance_type" {
  description = "Tipo da instancia de observabilidade (Grafana + Prometheus + Loki)"
  default     = "t3.medium"
}

variable "observability_allowed_cidr" {
  description = "CIDR autorizado para acessar Prometheus (9090) e Grafana (3001), ex: 0.0.0.0/0 ou 203.0.113.10/32"
  type        = string
  default     = "0.0.0.0/0"
  nullable    = true
}

variable "enable_observability_iam" {
  description = "Cria IAM role/policy/profile para observabilidade nas EC2 (requer permissao iam:CreateRole)"
  type        = bool
  default     = false
}

variable "observability_existing_instance_profile_name" {
  description = "Nome de um Instance Profile IAM ja existente para anexar nas EC2 (LabInstanceProfile no AWS Academy)"
  type        = string
  default     = "LabInstanceProfile"
}

variable "force_observability_aws_integrations" {
  description = "Forca CloudWatch Exporter mesmo sem IAM criado pelo Terraform"
  type        = bool
  default     = true
}

variable "enable_observability" {
  description = "Define se a infraestrutura de observabilidade (EC2 Grafana/Prometheus/Loki) deve ser provisionada"
  type        = bool
  default     = true
}

variable "enable_datalake_pipeline" {
  description = "Define se o pipeline analitico Medalhao (upload de dados, ETL Silver/Gold e catalogo Athena) deve ser executado"
  type        = bool
  default     = true
}

variable "auto_run_ansible" {
  description = "Dispara a execucao do Ansible Playbook automaticamente apos provisionar o Terraform"
  type        = bool
  default     = true
}

variable "enable_data_lake_iam" {
  description = "Cria IAM roles para Glue Crawlers e Jobs (bloqueado no AWS Academy - requer permissao iam:CreateRole)"
  type        = bool
  default     = false
}

variable "Key-All" {
  description = "Nome do Key Pair para acesso SSH"
  type        = string
}

# -- Banco de Dados MySQL (Container Docker na EC2 db) -------------------------
variable "rds_db_name" {
  description = "Nome do banco de dados inicial"
  default     = "sgpj"
}

variable "rds_username" {
  description = "Usuario administrador do MySQL"
  default     = "admin"
}

variable "rds_password" {
  description = "Senha do administrador do MySQL (container Docker na EC2 db)"
  type        = string
  default     = "sgpj96321"
  sensitive   = true
}

# -- Cache Redis (Container Docker na EC2 observability) -----------------------
variable "redis_port" {
  description = "Porta do servidor Redis"
  type        = number
  default     = 6379
}

variable "redis_password" {
  description = "Senha do servidor Redis (requirepass)"
  type        = string
  default     = "sgpj_redis_2026"
  sensitive   = true
}

variable "redis_maxmemory" {
  description = "Limite de memoria do cache Redis na instancia de observabilidade"
  type        = string
  default     = "256mb"
}

# -- Credenciais AWS (usadas para propagar ao WSL no provisioner local-exec) ----
# Lidas automaticamente das variaveis de ambiente AWS_ACCESS_KEY_ID etc.
variable "aws_access_key_id" {
  description = "AWS Access Key ID (propagado automaticamente do ambiente)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "aws_secret_access_key" {
  description = "AWS Secret Access Key (propagado automaticamente do ambiente)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "aws_session_token" {
  description = "AWS Session Token (propagado automaticamente do ambiente, necessario no AWS Academy)"
  type        = string
  default     = ""
  sensitive   = true
}
