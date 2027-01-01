resource "azurerm_log_analytics_workspace" "this" {
  count = var.features.diagnostic_logging ? 1 : 0

  name                = "log-${local.prefix}"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  sku                 = "PerGB2018"
  retention_in_days   = 180
  daily_quota_gb      = 10
  tags                = local.tags
}

locals {
  audited = var.features.diagnostic_logging ? merge(
    { key_vault = azurerm_key_vault.app.id },
    var.features.customer_managed_keys ? { key_vault_keys = azurerm_key_vault.keys[0].id } : {},
    var.features.storage ? { storage_blob = "${azurerm_storage_account.this[0].id}/blobServices/default" } : {},
    var.features.postgres ? { postgres = azurerm_postgresql_flexible_server.this[0].id } : {},
    var.features.document_intelligence ? { document_intelligence = azurerm_cognitive_account.document_intelligence[0].id } : {},
    var.features.service_bus ? { service_bus = azurerm_servicebus_namespace.this[0].id } : {},
    var.features.search ? { search = azurerm_search_service.this[0].id } : {},
  ) : {}
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = local.audited

  name                       = "all-logs"
  target_resource_id         = each.value
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this[0].id

  enabled_log {
    category_group = "allLogs"
  }
}
