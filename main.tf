locals {
  common_tags = merge({
    "iris:organization" = var.organization_name
    "iris:environment"  = var.environment
    "iris:version"      = var.iris_version
    "managed-by"        = "iris-terraform"
  }, var.tags)
}

module "k8s_sidecar" {
  count  = var.enable_k8s_sidecar ? 1 : 0
  source = "./modules/k8s-sidecar"

  organization_name = var.organization_name
  environment       = var.environment
  iris_version      = var.iris_version
  iris_license_key  = var.iris_license_key
  tags              = local.common_tags
}

module "evidence_vault_aws" {
  count  = var.enable_evidence_vault_aws ? 1 : 0
  source = "./modules/evidence-vault-aws"

  organization_name = var.organization_name
  environment       = var.environment
  iris_license_key  = var.iris_license_key
  github_org        = var.github_org
  github_repo       = var.github_repo
  tags              = local.common_tags
}

module "evidence_vault_azure" {
  count  = var.enable_evidence_vault_azure ? 1 : 0
  source = "./modules/evidence-vault-azure"

  organization_name = var.organization_name
  environment       = var.environment
  iris_license_key  = var.iris_license_key
  tags              = local.common_tags
}

module "evidence_vault_gcp" {
  count  = var.enable_evidence_vault_gcp ? 1 : 0
  source = "./modules/evidence-vault-gcp"

  organization_name = var.organization_name
  environment       = var.environment
  iris_license_key  = var.iris_license_key
  tags              = local.common_tags
}

module "github_oidc" {
  count  = var.enable_github_oidc ? 1 : 0
  source = "./modules/github-oidc"

  organization_name = var.organization_name
  environment       = var.environment
  github_org        = var.github_org
  github_repo       = var.github_repo
  tags              = local.common_tags
}
