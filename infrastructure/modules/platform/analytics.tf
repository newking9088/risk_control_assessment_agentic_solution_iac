resource "azurerm_network_security_group" "databricks" {
  count = var.features.databricks ? 1 : 0

  name                = "nsg-${local.prefix}-databricks"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.tags
}

resource "azurerm_subnet" "databricks" {
  for_each = var.features.databricks ? { public = 2, private = 3 } : {}

  name                 = "snet-databricks-${each.key}"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [cidrsubnet(var.address_space, 4, each.value)]

  delegation {
    name = "databricks"

    service_delegation {
      name = "Microsoft.Databricks/workspaces"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action",
        "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
        "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action",
      ]
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "databricks" {
  for_each = azurerm_subnet.databricks

  subnet_id                 = each.value.id
  network_security_group_id = azurerm_network_security_group.databricks[0].id
}

resource "azurerm_databricks_workspace" "this" {
  count = var.features.databricks ? 1 : 0

  name                              = "dbw-${local.prefix}"
  location                          = azurerm_resource_group.this.location
  resource_group_name               = azurerm_resource_group.this.name
  managed_resource_group_name       = "rg-${local.prefix}-databricks"
  sku                               = "premium"
  infrastructure_encryption_enabled = true
  tags                              = local.tags

  custom_parameters {
    no_public_ip                                         = true
    virtual_network_id                                   = azurerm_virtual_network.this.id
    public_subnet_name                                   = azurerm_subnet.databricks["public"].name
    private_subnet_name                                  = azurerm_subnet.databricks["private"].name
    public_subnet_network_security_group_association_id  = azurerm_subnet_network_security_group_association.databricks["public"].id
    private_subnet_network_security_group_association_id = azurerm_subnet_network_security_group_association.databricks["private"].id
  }
}

resource "azurerm_data_factory" "this" {
  count = var.features.data_factory ? 1 : 0

  name                             = "adf-${local.prefix}-${random_string.suffix.result}"
  location                         = azurerm_resource_group.this.location
  resource_group_name              = azurerm_resource_group.this.name
  managed_virtual_network_enabled  = true
  public_network_enabled           = false
  customer_managed_key_id          = one(local.encryption[*].key_id)
  customer_managed_key_identity_id = one(local.encryption[*].identity_id)
  tags                             = local.tags

  identity {
    type         = var.features.customer_managed_keys ? "SystemAssigned, UserAssigned" : "SystemAssigned"
    identity_ids = local.encryption[*].identity_id
  }

  depends_on = [azurerm_role_assignment.encryption]
}

resource "random_password" "synapse" {
  count = var.features.synapse ? 1 : 0

  length      = 32
  min_upper   = 4
  min_lower   = 4
  min_numeric = 4
  min_special = 4
}

resource "azurerm_storage_data_lake_gen2_filesystem" "synapse" {
  count = var.features.synapse ? 1 : 0

  name               = "synapse"
  storage_account_id = azurerm_storage_account.this[0].id
}

resource "azurerm_synapse_workspace" "this" {
  count = var.features.synapse ? 1 : 0

  name                                 = "syn-${local.prefix}-${random_string.suffix.result}"
  location                             = azurerm_resource_group.this.location
  resource_group_name                  = azurerm_resource_group.this.name
  storage_data_lake_gen2_filesystem_id = azurerm_storage_data_lake_gen2_filesystem.synapse[0].id
  sql_administrator_login              = "sqladmin"
  sql_administrator_login_password     = random_password.synapse[0].result
  managed_virtual_network_enabled      = true
  public_network_access_enabled        = false
  tags                                 = local.tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_synapse_spark_pool" "this" {
  count = var.features.synapse ? 1 : 0

  name                 = "spark"
  synapse_workspace_id = azurerm_synapse_workspace.this[0].id
  node_size_family     = "MemoryOptimized"
  node_size            = "Small"
  node_count           = 3
  spark_version        = "3.4"
  tags                 = local.tags

  auto_pause {
    delay_in_minutes = 15
  }
}
