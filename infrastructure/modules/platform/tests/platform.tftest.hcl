# These tests run against a stand-in for Azure, so they need no account.
mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000009"
      object_id = "00000000-0000-0000-0000-000000000008"
    }
  }
}

variables {
  name              = "rca"
  environment       = "dev"
  location          = "eastus2"
  address_space     = "10.20.0.0/20"
  allowed_ip_ranges = ["203.0.113.0/24"]
}

run "only_the_key_vault_by_default" {
  command = plan

  assert {
    condition     = length(output.secret_names) == 0 && keys(local.private_endpoints) == ["key_vault"]
    error_message = "With every feature off, only the application Key Vault may exist."
  }

  assert {
    condition     = azurerm_key_vault.app.purge_protection_enabled && one(azurerm_key_vault.app.network_acls).default_action == "Deny"
    error_message = "The Key Vault must refuse unknown networks and early deletion."
  }
}

run "every_feature_can_be_on" {
  command = plan

  variables {
    workload_object_id = "00000000-0000-0000-0000-000000000002"
    features = {
      customer_managed_keys = true
      diagnostic_logging    = true
      storage               = true
      redis                 = true
      postgres              = true
      document_intelligence = true
      service_bus           = true
      search                = true
      databricks            = true
      data_factory          = true
      synapse               = true
    }
  }

  assert {
    condition     = !azurerm_postgresql_flexible_server.this[0].public_network_access_enabled && azurerm_managed_redis.this[0].public_network_access == "Disabled"
    error_message = "The databases must not be reachable from the internet."
  }

  assert {
    condition = alltrue([
      one(azurerm_storage_account.this[0].network_rules).default_action == "Deny",
      one(azurerm_cognitive_account.document_intelligence[0].network_acls).default_action == "Deny",
      one(azurerm_servicebus_namespace.this[0].network_rule_set).default_action == "Deny",
    ])
    error_message = "Every service firewall must refuse unknown networks."
  }

  assert {
    condition     = azurerm_role_assignment.workload[0].role_definition_name == "Key Vault Secrets User"
    error_message = "The application may only read secrets in the Key Vault."
  }

  assert {
    condition = toset([for r in azurerm_role_assignment.workload_services : r.role_definition_name]) == toset([
      "Azure Service Bus Data Receiver",
      "Azure Service Bus Data Sender",
      "Cognitive Services User",
      "Search Index Data Contributor",
    ])
    error_message = "The application needs exactly these roles, and none that can manage a service."
  }

  assert {
    condition     = azurerm_managed_redis_access_policy_assignment.workload[0].object_id == var.workload_object_id
    error_message = "The application must be able to sign in to Redis."
  }

  assert {
    condition     = alltrue([for t in [azurerm_key_vault.app.tags, azurerm_storage_account.this[0].tags, azurerm_postgresql_flexible_server.this[0].tags] : t["environment"] == "dev" && t["product"] == "rca"])
    error_message = "Every resource must carry the common tags."
  }

  assert {
    condition     = contains(output.secret_names, "ADMIN-DATABASE-URL") && contains(output.secret_names, "STORAGE-PRIMARY-CONNECTION-STRING")
    error_message = "The application's deployment reads these secret names."
  }
}

run "no_application_identity_means_no_roles" {
  command = plan

  variables {
    features = {
      redis                 = true
      document_intelligence = true
      service_bus           = true
      search                = true
    }
  }

  assert {
    condition     = length(azurerm_role_assignment.workload_services) == 0 && length(azurerm_managed_redis_access_policy_assignment.workload) == 0
    error_message = "Without an application identity, nobody else may be given access."
  }
}

run "synapse_needs_storage" {
  command = plan

  variables {
    features = { synapse = true }
  }

  expect_failures = [var.features]
}

run "an_open_firewall_is_refused" {
  command = plan

  variables {
    allowed_ip_ranges = ["0.0.0.0/0"]
  }

  expect_failures = [var.allowed_ip_ranges]
}
