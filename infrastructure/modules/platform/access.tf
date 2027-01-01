# What the application may do on the services that accept only Entra ID sign-in.
# It can use the data in each service. It cannot change or delete the service.
locals {
  workload_roles = var.workload_object_id == null ? {} : merge(
    var.features.document_intelligence ? {
      read_documents = { role = "Cognitive Services User", scope = azurerm_cognitive_account.document_intelligence[0].id }
    } : {},
    var.features.service_bus ? {
      send_jobs    = { role = "Azure Service Bus Data Sender", scope = azurerm_servicebus_queue.jobs[0].id }
      receive_jobs = { role = "Azure Service Bus Data Receiver", scope = azurerm_servicebus_queue.jobs[0].id }
    } : {},
    var.features.search ? {
      search_index = { role = "Search Index Data Contributor", scope = azurerm_search_service.this[0].id }
    } : {},
  )
}

resource "azurerm_role_assignment" "workload_services" {
  for_each = local.workload_roles

  scope                = each.value.scope
  role_definition_name = each.value.role
  principal_id         = var.workload_object_id
}

# Redis has its own list of who may read and write, instead of an Azure role.
resource "azurerm_managed_redis_access_policy_assignment" "workload" {
  count = var.features.redis && var.workload_object_id != null ? 1 : 0

  managed_redis_id = azurerm_managed_redis.this[0].id
  object_id        = var.workload_object_id
}
