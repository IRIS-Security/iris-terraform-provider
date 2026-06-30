locals {
  bucket_name = lower("iris-evidence-vault-${replace(var.organization_name, "_", "-")}-${var.environment}")
  kms_alias   = "alias/iris-evidence-vault-${var.environment}"
}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

resource "aws_kms_key" "iris_vault" {
  description             = "IRIS Evidence Vault encryption key — ${var.organization_name}"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "Enable IAM User Permissions"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid    = "Allow IRIS vault service to use the key"
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_role.iris_vault.arn
        }
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt",
          "kms:DescribeKey",
        ]
        Resource = "*"
      },
    ]
  })

  tags = merge(var.tags, {
    Name    = "iris-vault-key"
    Purpose = "IRIS Evidence Vault tamper-evident signing"
  })
}

resource "aws_kms_alias" "iris_vault" {
  name          = local.kms_alias
  target_key_id = aws_kms_key.iris_vault.key_id
}

resource "aws_s3_bucket" "iris_vault" {
  bucket              = local.bucket_name
  object_lock_enabled = var.enable_object_lock
  tags                = merge(var.tags, { Name = local.bucket_name })
}

resource "aws_s3_bucket_versioning" "iris_vault" {
  bucket = aws_s3_bucket.iris_vault.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "iris_vault" {
  bucket = aws_s3_bucket.iris_vault.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.iris_vault.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "iris_vault" {
  bucket                  = aws_s3_bucket.iris_vault.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "iris_vault" {
  bucket = aws_s3_bucket.iris_vault.id

  rule {
    id     = "iris-3-year-retention"
    status = "Enabled"

    filter {
      prefix = "evidence/"
    }

    noncurrent_version_expiration {
      noncurrent_days = 1095
    }

    transition {
      days          = 90
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 365
      storage_class = "GLACIER"
    }

    expiration {
      days = 1125
    }
  }

  rule {
    id     = "iris-gdpr-erasure"
    status = "Enabled"

    filter {
      prefix = "erasure/"
    }

    expiration {
      days = 2555
    }
  }
}

resource "aws_s3_bucket_object_lock_configuration" "iris_vault" {
  count  = var.enable_object_lock ? 1 : 0
  bucket = aws_s3_bucket.iris_vault.id

  rule {
    default_retention {
      mode = "GOVERNANCE"
      days = 1095
    }
  }
}

resource "aws_cloudwatch_log_group" "iris_vault" {
  name              = "/iris/evidence-vault/${var.environment}"
  retention_in_days = 1096 # ~3 years (CO-RR-001); AWS allows 1096, not 1095
  kms_key_id        = aws_kms_key.iris_vault.arn
  tags              = var.tags
}

resource "aws_cloudwatch_metric_alarm" "vault_write_failures" {
  alarm_name          = "iris-vault-write-failures-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "VaultWriteErrors"
  namespace           = "IRIS/EvidenceVault"
  period              = 300
  statistic           = "Sum"
  threshold           = 5
  alarm_description   = "IRIS Evidence Vault write failures exceeded threshold"
  alarm_actions       = var.alert_sns_topic_arns
  tags                = var.tags
}

resource "aws_cloudwatch_metric_alarm" "compliance_drift" {
  alarm_name          = "iris-compliance-drift-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ComplianceViolations"
  namespace           = "IRIS/Compliance"
  period              = 3600
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "IRIS detected new compliance violations"
  alarm_actions       = var.alert_sns_topic_arns
  treat_missing_data  = "notBreaching"
  tags                = var.tags
}

resource "aws_iam_role" "iris_vault" {
  name = "iris-evidence-vault-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [{
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "ec2.amazonaws.com" }
      }],
      var.github_org != "" && var.github_repo != "" ? [{
        Action = "sts:AssumeRoleWithWebIdentity"
        Effect = "Allow"
        Principal = {
          Federated = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com"
        }
        Condition = {
          StringLike = {
            "token.actions.githubusercontent.com:sub" = "repo:${var.github_org}/${var.github_repo}:*"
          }
        }
      }] : []
    )
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "iris_vault" {
  name = "iris-vault-access"
  role = aws_iam_role.iris_vault.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "VaultWrite"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket",
        ]
        Resource = [
          aws_s3_bucket.iris_vault.arn,
          "${aws_s3_bucket.iris_vault.arn}/*",
        ]
      },
      {
        Sid    = "VaultEncryption"
        Effect = "Allow"
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt",
          "kms:DescribeKey",
        ]
        Resource = aws_kms_key.iris_vault.arn
      },
      {
        Sid    = "CloudWatchMetrics"
        Effect = "Allow"
        Action = ["cloudwatch:PutMetricData"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "cloudwatch:namespace" = ["IRIS/EvidenceVault", "IRIS/Compliance"]
          }
        }
      },
    ]
  })
}
