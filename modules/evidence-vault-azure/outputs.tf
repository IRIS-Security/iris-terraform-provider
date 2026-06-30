output "storage_account_name" {
  value = azurerm_storage_account.iris_vault.name
}

output "container_name" {
  value = azurerm_storage_container.iris_vault.name
}

output "key_vault_name" {
  value = azurerm_key_vault.iris_vault.name
}

output "key_vault_uri" {
  value = azurerm_key_vault.iris_vault.vault_uri
}

output "resource_group_name" {
  value = azurerm_resource_group.iris_vault.name
}
