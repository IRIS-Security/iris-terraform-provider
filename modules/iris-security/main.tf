# Copyright 2024-2025 Gilbert Martin / IRIS Security, Inc.
# All Rights Reserved.

# Extends the existing evidence-vault-aws KMS pattern.
# Adds: Secrets Manager secrets for IRIS config, IAM role per environment.

# KMS key (reuse existing pattern from evidence-vault-aws)
resource "aws_kms_key" "iris_env" {
  description             = "IRIS environment key — ${var.organization_name} ${var.environment}"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  tags                    = var.tags
}

# Secrets Manager — IRIS config secrets
resource "aws_secretsmanager_secret" "iris_db_password" {
  name        = "/iris/${var.environment_id}/db_password"
  description = "IRIS DB password — ${var.organization_name} ${var.environment}"
  kms_key_id  = aws_kms_key.iris_env.id
  tags        = var.tags
}

resource "aws_secretsmanager_secret" "iris_jwt_secret" {
  name        = "/iris/${var.environment_id}/jwt_secret"
  description = "IRIS JWT signing secret"
  kms_key_id  = aws_kms_key.iris_env.id
  tags        = var.tags
}

resource "random_password" "jwt_secret" {
  length  = 64
  special = true
}

resource "aws_secretsmanager_secret_version" "iris_jwt_secret" {
  secret_id     = aws_secretsmanager_secret.iris_jwt_secret.id
  secret_string = random_password.jwt_secret.result
}

# IAM role for IRIS API service
resource "aws_iam_role" "iris_api" {
  name = "iris-api-${var.organization_name}-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "iris_api_secrets" {
  name = "iris-api-secrets"
  role = aws_iam_role.iris_api.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
        Resource = ["arn:aws:secretsmanager:*:*:secret:/iris/${var.environment_id}/*"]
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt", "kms:GenerateDataKey", "kms:DescribeKey"]
        Resource = [aws_kms_key.iris_env.arn]
      }
    ]
  })
}
