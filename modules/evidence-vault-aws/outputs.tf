output "bucket_name" {
  value = aws_s3_bucket.iris_vault.id
}

output "bucket_arn" {
  value = aws_s3_bucket.iris_vault.arn
}

output "kms_key_arn" {
  value     = aws_kms_key.iris_vault.arn
  sensitive = true
}

output "kms_key_id" {
  value = aws_kms_key.iris_vault.key_id
}

output "vault_role_arn" {
  value = aws_iam_role.iris_vault.arn
}

output "region" {
  value = data.aws_region.current.region
}

output "cloudwatch_log_group" {
  value = aws_cloudwatch_log_group.iris_vault.name
}
