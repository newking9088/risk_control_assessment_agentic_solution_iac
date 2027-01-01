resource "azurerm_storage_account" "this" {
  count = var.features.storage ? 1 : 0

  name                              = "st${var.name}${var.environment}${random_string.suffix.result}"
  location                          = azurerm_resource_group.this.location
  resource_group_name               = azurerm_resource_group.this.name
  account_tier                      = "Standard"
  account_replication_type          = "GRS"
  is_hns_enabled                    = true
  infrastructure_encryption_enabled = true
  min_tls_version                   = "TLS1_2"
  allow_nested_items_to_be_public   = false
  tags                              = local.tags

  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
    ip_rules       = var.allowed_ip_ranges
  }

  dynamic "identity" {
    for_each = local.encryption
    content {
      type         = "UserAssigned"
      identity_ids = [identity.value.identity_id]
    }
  }

  dynamic "customer_managed_key" {
    for_each = local.encryption
    content {
      key_vault_key_id          = customer_managed_key.value.versionless_key_id
      user_assigned_identity_id = customer_managed_key.value.identity_id
    }
  }

  depends_on = [azurerm_role_assignment.encryption]
}

resource "azurerm_storage_container" "documents" {
  count = var.features.storage ? 1 : 0

  name                  = "documents"
  storage_account_id    = azurerm_storage_account.this[0].id
  container_access_type = "private"
}

resource "random_password" "postgres" {
  count = var.features.postgres ? 1 : 0

  length      = 32
  min_upper   = 4
  min_lower   = 4
  min_numeric = 4
  min_special = 4
}

resource "azurerm_postgresql_flexible_server" "this" {
  count = var.features.postgres ? 1 : 0

  name                          = "psql-${local.prefix}-${random_string.suffix.result}"
  location                      = azurerm_resource_group.this.location
  resource_group_name           = azurerm_resource_group.this.name
  version                       = "16"
  sku_name                      = "GP_Standard_D2ds_v5"
  storage_mb                    = 65536
  backup_retention_days         = var.environment == "prod" ? 35 : 7
  administrator_login           = "dbadmin"
  administrator_password        = random_password.postgres[0].result
  delegated_subnet_id           = azurerm_subnet.postgres[0].id
  private_dns_zone_id           = azurerm_private_dns_zone.this["postgres"].id
  public_network_access_enabled = false
  tags                          = local.tags

  authentication {
    active_directory_auth_enabled = true
    password_auth_enabled         = true
    tenant_id                     = data.azurerm_client_config.current.tenant_id
  }

  dynamic "identity" {
    for_each = local.encryption
    content {
      type         = "UserAssigned"
      identity_ids = [identity.value.identity_id]
    }
  }

  dynamic "customer_managed_key" {
    for_each = local.encryption
    content {
      key_vault_key_id                  = customer_managed_key.value.key_id
      primary_user_assigned_identity_id = customer_managed_key.value.identity_id
    }
  }

  lifecycle {
    # Azure picks a zone when the server is created.
    ignore_changes = [zone]
  }

  depends_on = [
    azurerm_private_dns_zone_virtual_network_link.this,
    azurerm_role_assignment.encryption,
  ]
}

resource "azurerm_postgresql_flexible_server_configuration" "this" {
  for_each = var.features.postgres ? {
    "azure.extensions"           = "VECTOR,PGCRYPTO,CITEXT,UUID-OSSP"
    "connection_throttle.enable" = "on"
    "log_checkpoints"            = "on"
    "log_connections"            = "on"
  } : {}

  name      = each.key
  server_id = azurerm_postgresql_flexible_server.this[0].id
  value     = each.value
}

resource "azurerm_postgresql_flexible_server_database" "app" {
  count = var.features.postgres ? 1 : 0

  name      = "appdb"
  server_id = azurerm_postgresql_flexible_server.this[0].id
  charset   = "UTF8"
  collation = "en_US.utf8"

  lifecycle {
    prevent_destroy = true
  }
}

# Clients sign in with Entra ID. There is no access key to leak.
resource "azurerm_managed_redis" "this" {
  count = var.features.redis ? 1 : 0

  name                  = "redis-${local.prefix}-${random_string.suffix.result}"
  location              = azurerm_resource_group.this.location
  resource_group_name   = azurerm_resource_group.this.name
  sku_name              = "Balanced_B0"
  public_network_access = "Disabled"
  tags                  = local.tags

  default_database {
    access_keys_authentication_enabled = false
    client_protocol                    = "Encrypted"
  }
}
