output "resource_group_name" {
  description = "Resource group that holds everything."
  value       = azurerm_resource_group.this.name
}

output "key_vault_uri" {
  description = "Address the application reads its secrets from."
  value       = azurerm_key_vault.app.vault_uri
}

output "secret_names" {
  description = "Names of the secrets that were written, without their values."
  value       = nonsensitive(keys(local.secrets))
}

output "virtual_network_id" {
  description = "Network to connect the application's cluster to."
  value       = azurerm_virtual_network.this.id
}
