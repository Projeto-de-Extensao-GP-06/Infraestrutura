# EC2 instances use instance roles for ECR, SSM and (backend only) app secrets.
# When existing_instance_profile_name is set (e.g. LabInstanceProfile on AWS Academy), skip creating new IAM resources.
resource "aws_iam_role" "ec2" {
  count = var.existing_instance_profile_name == "" ? 1 : 0
  name  = "${var.project_name}-infra-simples-ec2"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role" "backend" {
  count = var.existing_instance_profile_name == "" ? 1 : 0
  name  = "${var.project_name}-infra-simples-backend"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  count      = var.existing_instance_profile_name == "" ? 1 : 0
  role       = aws_iam_role.ec2[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "backend_ssm" {
  count      = var.existing_instance_profile_name == "" ? 1 : 0
  role       = aws_iam_role.backend[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "ecr_pull" {
  count = var.existing_instance_profile_name == "" ? 1 : 0
  name  = "ecr-pull"
  role  = aws_iam_role.ec2[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ecr:GetAuthorizationToken"]
      Resource = "*"
      }, {
      Effect   = "Allow"
      Action   = ["ecr:BatchCheckLayerAvailability", "ecr:GetDownloadUrlForLayer", "ecr:BatchGetImage"]
      Resource = [aws_ecr_repository.frontend.arn]
    }]
  })
}

resource "aws_iam_role_policy" "backend_ecr_pull" {
  count = var.existing_instance_profile_name == "" ? 1 : 0
  name  = "ecr-pull"
  role  = aws_iam_role.backend[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ecr:GetAuthorizationToken"]
      Resource = "*"
      }, {
      Effect   = "Allow"
      Action   = ["ecr:BatchCheckLayerAvailability", "ecr:GetDownloadUrlForLayer", "ecr:BatchGetImage"]
      Resource = [aws_ecr_repository.backend.arn, aws_ecr_repository.agent.arn]
    }]
  })
}

resource "aws_iam_role_policy" "read_app_secret" {
  count = var.existing_instance_profile_name == "" && var.app_secrets_arn != "" ? 1 : 0
  name  = "read-app-secret"
  role  = aws_iam_role.backend[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = var.app_secrets_arn
    }]
  })
}

resource "aws_iam_instance_profile" "ec2" {
  count = var.existing_instance_profile_name == "" ? 1 : 0
  name  = "${var.project_name}-infra-simples-ec2"
  role  = aws_iam_role.ec2[0].name
}

resource "aws_iam_instance_profile" "backend" {
  count = var.existing_instance_profile_name == "" ? 1 : 0
  name  = "${var.project_name}-infra-simples-backend"
  role  = aws_iam_role.backend[0].name
}
