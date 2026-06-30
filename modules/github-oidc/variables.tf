variable "organization_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "github_org" {
  description = "GitHub organization name. e.g. gimartinb"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name. e.g. iris-sdk"
  type        = string
}

variable "create_oidc_provider" {
  description = "Create the GitHub OIDC provider. Set false if it already exists in your account."
  type        = bool
  default     = true
}
