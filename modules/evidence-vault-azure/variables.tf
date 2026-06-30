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

variable "azure_location" {
  description = "Azure region. Use eastus or westus2 for FedRAMP."
  type        = string
  default     = "eastus"
}

variable "alert_email_addresses" {
  description = "Email addresses for compliance drift and vault alerts."
  type        = list(string)
  default     = []
}
