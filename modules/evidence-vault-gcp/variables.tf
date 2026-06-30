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

variable "gcp_region" {
  description = "GCP region. Must be FedRAMP-authorized for federal deployments."
  type        = string
  default     = "us-central1"

  validation {
    condition = contains([
      "us-central1", "us-east1", "us-east4",
      "us-west1", "us-west2", "us-west3", "us-west4",
    ], var.gcp_region)
    error_message = "For FedRAMP compliance, gcp_region must be a FedRAMP-authorized US region."
  }
}

variable "lock_retention_policy" {
  description = "Lock the GCS retention policy for tamper-evident audit trail."
  type        = bool
  default     = false
}
