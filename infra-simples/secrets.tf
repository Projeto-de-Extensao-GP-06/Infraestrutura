# ------------------------------------------------------------------------------
# Secrets Manager (optional, created when app_secrets_arn is empty and app_secrets is provided)
# ------------------------------------------------------------------------------

resource "aws_secretsmanager_secret" "app" {
  count                   = var.app_secrets_arn == "" && length(var.app_secrets) > 0 ? 1 : 0
  name_prefix             = "${var.project_name}-app-secrets-"
  recovery_window_in_days = 0

  tags = {
    Name = "${var.project_name}-app-secrets"
  }
}

resource "aws_secretsmanager_secret_version" "app" {
  count         = var.app_secrets_arn == "" && length(var.app_secrets) > 0 ? 1 : 0
  secret_id     = aws_secretsmanager_secret.app[0].id
  secret_string = jsonencode(var.app_secrets)
}
