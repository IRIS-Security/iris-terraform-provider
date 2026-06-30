locals {
  resource_group_name  = "iris-evidence-vault-${var.organization_name}-${var.environment}"
  storage_account_name = substr(lower(replace("iris${replace(var.organization_name, "-", "")}${var.environment}", "_", "")), 0, 24)
  key_vault_name       = "iris-vault-${var.environment}"
}

data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "iris_vault" {
  name     = local.resource_group_name
  location = var.azure_location
  tags     = var.tags
}

resource "azurerm_key_vault" "iris_vault" {
  name                = local.key_vault_name
  location            = azurerm_resource_group.iris_vault.location
  resource_group_name = azurerm_resource_group.iris_vault.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  purge_protection_enabled   = true
  soft_delete_retention_days = 90

  tags = var.tags
}

resource "azurerm_key_vault_key" "iris_vault" {
  name         = "iris-vault-key"
  key_vault_id = azurerm_key_vault.iris_vault.id
  key_type     = "RSA"
  key_size     = 2048
  key_opts     = ["decrypt", "encrypt", "sign", "verify", "wrapKey", "unwrapKey"]
}

resource "azurerm_storage_account" "iris_vault" {
  name                     = local.storage_account_name
  resource_group_name      = azurerm_resource_group.iris_vault.name
  location                 = azurerm_resource_group.iris_vault.location
  account_tier             = "Standard"
  account_replication_type = "GRS"

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 365 # Azure soft-delete max; 3-year CO-RR-001 retention via immutability below
    }

    container_delete_retention_policy {
      days = 365
    }
  }

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

resource "azurerm_storage_container" "iris_vault" {
  name                  = "evidence-vault"
  storage_account_name  = azurerm_storage_account.iris_vault.name
  container_access_type = "private"
}

resource "azurerm_storage_container_immutability_policy" "iris_vault" {
  storage_container_resource_manager_id = azurerm_storage_container.iris_vault.id
  immutability_period_in_days             = 1095
  protected_append_writes_enabled         = true
}

resource "azurerm_monitor_action_group" "iris_alerts" {
  count               = length(var.alert_email_addresses) > 0 ? 1 : 0
  name                = "iris-alerts-${var.environment}"
  resource_group_name = azurerm_resource_group.iris_vault.name
  short_name          = "iris-alerts"

  dynamic "email_receiver" {
    for_each = var.alert_email_addresses
    content {
      name          = "iris-alert-${email_receiver.key}"
      email_address = email_receiver.value
    }
  }
}
