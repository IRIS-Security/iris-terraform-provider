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
  description = "GitHub organization name. e.g. my-org"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name. e.g. my-repo"
  type        = string
}

variable "create_oidc_provider" {
  description = "Create the GitHub OIDC provider. Set false if it already exists in your account."
  type        = bool
  default     = true
}
