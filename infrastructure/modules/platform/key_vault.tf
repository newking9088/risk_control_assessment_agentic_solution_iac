# The application Key Vault is always created. Every other service writes its
# connection details here, and the application reads them from here.
resource "azurerm_key_vault" "app" {
  name                       = "kv-${local.prefix}-${random_string.suffix.result}"
  location                   = azurerm_resource_group.this.location
  resource_group_name        = azurerm_resource_group.this.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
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

# Whoever runs Terraform writes the secrets.
resource "azurerm_role_assignment" "deployer" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

resource "azurerm_role_assignment" "admins" {
  for_each = var.admin_object_ids

  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = each.value
}

resource "azurerm_role_assignment" "workload" {
  count = var.workload_object_id == null ? 0 : 1

  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = var.workload_object_id
}

locals {
  # The names are a contract with the application and its deployment. The
  # values also end up in the Terraform state, so protect the state.
  secrets = merge(
    var.features.storage ? {
      STORAGE-PRIMARY-CONNECTION-STRING = azurerm_storage_account.this[0].primary_connection_string
    } : {},
    var.features.redis ? {
      REDIS-HOST = azurerm_managed_redis.this[0].hostname
    } : {},
    var.features.postgres ? {
      DB-HOST            = azurerm_postgresql_flexible_server.this[0].fqdn
      DB-PORT            = "5432"
      DB-ADMIN-USER-NAME = azurerm_postgresql_flexible_server.this[0].administrator_login
      DB-ADMIN-PASSWORD  = random_password.postgres[0].result
      ADMIN-DATABASE-URL = "postgresql://${azurerm_postgresql_flexible_server.this[0].administrator_login}:${urlencode(random_password.postgres[0].result)}@${azurerm_postgresql_flexible_server.this[0].fqdn}:5432/${azurerm_postgresql_flexible_server_database.app[0].name}?sslmode=require"
    } : {},
    var.features.service_bus ? {
      SERVICEBUS-NAME = azurerm_servicebus_namespace.this[0].name
    } : {},
    var.features.search ? {
      SEARCH-NAME = azurerm_search_service.this[0].name
    } : {},
    var.features.databricks ? {
      WORKSPACE-URL = azurerm_databricks_workspace.this[0].workspace_url
      WORKSPACE-ID  = azurerm_databricks_workspace.this[0].workspace_id
    } : {},
    var.features.data_factory ? {
      DATA-FACTORY-NAME = azurerm_data_factory.this[0].name
      DATA-FACTORY-ID   = azurerm_data_factory.this[0].id
    } : {},
    var.features.synapse ? {
      SYNAPSE-ADMIN-USER     = azurerm_synapse_workspace.this[0].sql_administrator_login
      SYNAPSE-ADMIN-PASSWORD = random_password.synapse[0].result
    } : {},
  )
}

resource "azurerm_key_vault_secret" "this" {
  for_each = local.secrets

  name         = each.key
  value        = each.value
  content_type = "text/plain"
  key_vault_id = azurerm_key_vault.app.id
  tags         = local.tags

  depends_on = [azurerm_role_assignment.deployer]
}
