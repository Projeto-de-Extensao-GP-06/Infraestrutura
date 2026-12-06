# ------------------------------------------------------------------------------
# EC2 Instances
# ------------------------------------------------------------------------------

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

locals {
  ec2_ami_id                = var.ami_id != "" ? var.ami_id : data.aws_ami.ubuntu.id
  effective_app_secrets_arn = var.app_secrets_arn != "" ? var.app_secrets_arn : try(aws_secretsmanager_secret.app[0].arn, "")
}

# Preserve the original singleton address when the frontend becomes a small pool.
moved {
  from = aws_instance.frontend
  to   = aws_instance.frontend[0]
}

# Frontend EC2 instances (private subnets; traffic enters through the public ALB)
resource "aws_instance" "frontend" {
  count                  = var.frontend_instance_count
  ami                    = local.ec2_ami_id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.private[count.index % length(aws_subnet.private)].id
  vpc_security_group_ids = [aws_security_group.app.id]

  associate_public_ip_address = false
  iam_instance_profile        = var.existing_instance_profile_name != "" ? var.existing_instance_profile_name : aws_iam_instance_profile.ec2[0].name

  user_data = templatefile("${path.module}/scripts/frontend.sh.tftpl", {
    region             = var.region
    frontend_image     = aws_ecr_repository.frontend.repository_url
    backend_private_ip = aws_instance.backend.private_ip
    project_name       = var.project_name
  })

  user_data_replace_on_change = true

  tags = {
    Name = "${var.project_name}-frontend"
  }
}

# Backend EC2 runs the Java API, Agent-Backend, MySQL and RabbitMQ on a private Docker network.
resource "aws_instance" "backend" {
  ami                    = local.ec2_ami_id
  instance_type          = var.backend_instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.private[0].id
  vpc_security_group_ids = [aws_security_group.backend.id]

  associate_public_ip_address = false
  iam_instance_profile        = var.existing_instance_profile_name != "" ? var.existing_instance_profile_name : aws_iam_instance_profile.backend[0].name

  user_data_base64 = base64gzip(templatefile("${path.module}/scripts/backend.sh.tftpl", {
    region          = var.region
    project_name    = var.project_name
    backend_image   = aws_ecr_repository.backend.repository_url
    agent_image     = aws_ecr_repository.agent.repository_url
    app_secrets_arn = local.effective_app_secrets_arn
    db_name         = var.db_name
    db_username     = var.db_username
    schema_sql_b64  = filebase64("${path.module}/scripts/schema.sql")
  }))

  user_data_replace_on_change = true

  tags = {
    Name = "${var.project_name}-backend"
  }
}

# Observability EC2 Instance (optional)
resource "aws_instance" "observability" {
  count                  = var.enable_observability ? 1 : 0
  ami                    = local.ec2_ami_id
  instance_type          = var.observability_instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = var.enable_observability ? [aws_security_group.observability[0].id] : []
  iam_instance_profile   = var.existing_instance_profile_name != "" ? var.existing_instance_profile_name : aws_iam_instance_profile.ec2[0].name

  associate_public_ip_address = true

  user_data = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y docker.io docker-compose
              systemctl start docker
              systemctl enable docker
              # Run Grafana, Prometheus, and Loki containers
              docker run -d --name prometheus -p 9090:9090 prom/prometheus
              docker run -d --name grafana -p 3000:3000 grafana/grafana
              docker run -d --name loki -p 3100:3100 grafana/loki
              EOF

  tags = {
    Name = "${var.project_name}-observability"
  }
}
