# ------------------------------------------------------------------------------
# EC2 Instances
# ------------------------------------------------------------------------------

# Preserve the original singleton address when the frontend becomes a small pool.
moved {
  from = aws_instance.frontend
  to   = aws_instance.frontend[0]
}

# Frontend EC2 instances (private subnets; traffic enters through the public ALB)
resource "aws_instance" "frontend" {
  count                  = var.frontend_instance_count
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.private[count.index % length(aws_subnet.private)].id
  vpc_security_group_ids = [aws_security_group.app.id]

  associate_public_ip_address = false
  iam_instance_profile        = aws_iam_instance_profile.ec2.name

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
  ami                    = var.ami_id
  instance_type          = var.backend_instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.private[0].id
  vpc_security_group_ids = [aws_security_group.backend.id]

  associate_public_ip_address = false
  iam_instance_profile        = aws_iam_instance_profile.backend.name

  user_data = templatefile("${path.module}/scripts/backend.sh.tftpl", {
    region          = var.region
    project_name    = var.project_name
    backend_image   = aws_ecr_repository.backend.repository_url
    agent_image     = aws_ecr_repository.agent.repository_url
    app_secrets_arn = var.app_secrets_arn
    db_name         = var.db_name
    db_username     = var.db_username
  })

  tags = {
    Name = "${var.project_name}-backend"
  }
}

# Observability EC2 Instance (optional)
resource "aws_instance" "observability" {
  count                  = var.enable_observability ? 1 : 0
  ami                    = var.ami_id
  instance_type          = var.observability_instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = var.enable_observability ? [aws_security_group.observability[0].id] : []
  iam_instance_profile   = aws_iam_instance_profile.ec2.name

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
