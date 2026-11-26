# ------------------------------------------------------------------------------
# EC2 Instances
# ------------------------------------------------------------------------------

# Frontend EC2 Instance (1 instance in public subnet)
resource "aws_instance" "frontend" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.app.id]

  associate_public_ip_address = true

  user_data = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y docker.io docker-compose
              systemctl start docker
              systemctl enable docker
              EOF

  tags = {
    Name = "${var.project_name}-frontend"
  }
}

# Backend EC2 Instance (1 instance in private subnet with MySQL)
resource "aws_instance" "backend" {
  ami                    = var.ami_id
  instance_type          = var.backend_instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.private[0].id
  vpc_security_group_ids = [aws_security_group.backend.id]

  associate_public_ip_address = false

  user_data = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y docker.io docker-compose
              systemctl start docker
              systemctl enable docker
              docker run -d \
                --name mysql \
                -e MYSQL_ROOT_PASSWORD="${var.db_password}" \
                -e MYSQL_DATABASE="${var.db_name}" \
                -e MYSQL_USER="${var.db_username}" \
                -e MYSQL_PASSWORD="${var.db_password}" \
                -p 3306:3306 \
                mysql:8.0
              EOF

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
