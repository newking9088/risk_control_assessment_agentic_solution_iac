# Customer-managed keys: a second vault holds one key, and one identity that
# the services use to reach it.
resource "azurerm_key_vault" "keys" {
  count = var.features.customer_managed_keys ? 1 : 0

  name                       = "kvk-${local.prefix}-${random_string.suffix.result}"
  location                   = azurerm_resource_group.this.location
  resource_group_name        = azurerm_resource_group.this.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "premium"
  rbac_authorization_enabled = true
  purge_protection_enabled   = true
  soft_delete_retention_days = 90
  tags                       = local.tags

  network_acls {
    bypass         = "AzureServices"
    default_action = "Deny"
    ip_rules       = var.allowed_ip_ranges
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_role_assignment" "key_deployer" {
  count = var.features.customer_managed_keys ? 1 : 0

  scope                = azurerm_key_vault.keys[0].id
  role_definition_name = "Key Vault Crypto Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

resource "azurerm_key_vault_key" "services" {
  count = var.features.customer_managed_keys ? 1 : 0

  name         = "services"
  key_vault_id = azurerm_key_vault.keys[0].id
  key_type     = "RSA-HSM"
  key_size     = 3072
  key_opts     = ["wrapKey", "unwrapKey"]
  tags         = local.tags

  rotation_policy {
    expire_after         = "P2Y"
    notify_before_expiry = "P30D"

    automatic {
      time_before_expiry = "P60D"
    }
  }

  depends_on = [azurerm_role_assignment.key_deployer]
}

resource "azurerm_user_assigned_identity" "encryption" {
  count = var.features.customer_managed_keys ? 1 : 0

  name                = "id-${local.prefix}-encryption"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.tags
}

# This role can wrap and unwrap with a key. It cannot read or change it.
resource "azurerm_role_assignment" "encryption" {
  count = var.features.customer_managed_keys ? 1 : 0

  scope                = azurerm_key_vault.keys[0].id
  role_definition_name = "Key Vault Crypto Service Encryption User"
  principal_id         = azurerm_user_assigned_identity.encryption[0].principal_id
}

locals {
  # A list with one entry when the feature is on, for use in dynamic blocks.
  encryption = var.features.customer_managed_keys ? [{
    identity_id        = azurerm_user_assigned_identity.encryption[0].id
    identity_client_id = azurerm_user_assigned_identity.encryption[0].client_id
    key_id             = azurerm_key_vault_key.services[0].id
    versionless_key_id = azurerm_key_vault_key.services[0].versionless_id
  }] : []
}
