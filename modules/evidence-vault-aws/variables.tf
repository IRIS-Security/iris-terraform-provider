variable "organization_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "iris_license_key" {
  type      = string
  sensitive = true
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "enable_object_lock" {
  description = "Enable S3 Object Lock for tamper-evident audit trail. Required for FedRAMP AU-9."
  type        = bool
  default     = true
}

variable "alert_sns_topic_arns" {
  description = "SNS topic ARNs for CloudWatch alarms. Used for drift and vault failure alerts."
  type        = list(string)
  default     = []
}

variable "github_org" {
  description = "GitHub organization for OIDC trust."
  type        = string
  default     = ""
}

variable "github_repo" {
  description = "GitHub repository for OIDC trust."
  type        = string
  default     = ""
}
