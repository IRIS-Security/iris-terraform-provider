# Copyright 2024-2025 Gilbert Martin / IRIS Security, Inc.
# All Rights Reserved.

output "kms_key_arn" {
  value = aws_kms_key.iris_env.arn
}

output "db_password_secret_arn" {
  value = aws_secretsmanager_secret.iris_db_password.arn
}

output "jwt_secret_arn" {
  value = aws_secretsmanager_secret.iris_jwt_secret.arn
}

output "api_role_arn" {
  value = aws_iam_role.iris_api.arn
}
