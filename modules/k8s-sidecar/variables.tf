variable "organization_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "iris_version" {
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

variable "controller_replicas" {
  description = "Number of IRIS controller replicas. Use 2+ for HA."
  type        = number
  default     = 2
}

variable "log_level" {
  description = "IRIS log level. Use info for production, debug for troubleshooting."
  type        = string
  default     = "info"

  validation {
    condition     = contains(["debug", "info", "warn", "error"], var.log_level)
    error_message = "log_level must be debug, info, warn, or error."
  }
}

variable "vault_sync_enabled" {
  description = "Enable cloud sync for Evidence Vault. Requires Pro license."
  type        = bool
  default     = false
}

variable "vault_bucket_name" {
  description = "S3/GCS/Azure bucket for Evidence Vault sync."
  type        = string
  default     = ""
}

variable "default_compliance_tags" {
  description = "Compliance frameworks applied to all governed agents."
  type        = list(string)
  default     = ["colorado-ai-act"]
}

variable "webhook_ca_bundle" {
  description = "Base64 CA bundle for webhook TLS verification."
  type        = string
  default     = ""
}
