resource "azurerm_cognitive_account" "document_intelligence" {
  count = var.features.document_intelligence ? 1 : 0

  name                  = "di-${local.prefix}-${random_string.suffix.result}"
  location              = azurerm_resource_group.this.location
  resource_group_name   = azurerm_resource_group.this.name
  kind                  = "FormRecognizer"
  sku_name              = "S0"
  custom_subdomain_name = "di-${local.prefix}-${random_string.suffix.result}"
  local_auth_enabled    = false
  tags                  = local.tags

  network_acls {
    default_action = "Deny"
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
      key_vault_key_id   = customer_managed_key.value.key_id
      identity_client_id = customer_managed_key.value.identity_client_id
    }
  }

  depends_on = [azurerm_role_assignment.encryption]
}

resource "azurerm_servicebus_namespace" "this" {
  count = var.features.service_bus ? 1 : 0

  name                         = "sb-${local.prefix}-${random_string.suffix.result}"
  location                     = azurerm_resource_group.this.location
  resource_group_name          = azurerm_resource_group.this.name
  sku                          = "Premium"
  capacity                     = 1
  premium_messaging_partitions = 1
  local_auth_enabled           = false
  tags                         = local.tags

  network_rule_set {
    default_action           = "Deny"
    trusted_services_allowed = true
    ip_rules                 = var.allowed_ip_ranges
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
      identity_id                       = customer_managed_key.value.identity_id
      infrastructure_encryption_enabled = true
    }
  }

  depends_on = [azurerm_role_assignment.encryption]
}

resource "azurerm_servicebus_queue" "jobs" {
  count = var.features.service_bus ? 1 : 0

  name                                    = "jobs"
  namespace_id                            = azurerm_servicebus_namespace.this[0].id
  lock_duration                           = "PT1M"
  default_message_ttl                     = "P1D"
  requires_duplicate_detection            = true
  duplicate_detection_history_time_window = "PT10M"
  dead_lettering_on_message_expiration    = true
}

resource "azurerm_search_service" "this" {
  count = var.features.search ? 1 : 0

  name                         = "srch-${local.prefix}-${random_string.suffix.result}"
  location                     = azurerm_resource_group.this.location
  resource_group_name          = azurerm_resource_group.this.name
  sku                          = "standard"
  local_authentication_enabled = false
  allowed_ips                  = var.allowed_ip_ranges
  tags                         = local.tags
}
