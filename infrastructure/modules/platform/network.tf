resource "azurerm_virtual_network" "this" {
  name                = "vnet-${local.prefix}"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  address_space       = [var.address_space]
  tags                = local.tags
}

resource "azurerm_subnet" "private_endpoints" {
  name                 = "snet-private-endpoints"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [cidrsubnet(var.address_space, 4, 0)]
}

# PostgreSQL runs inside the network, in a subnet of its own.
resource "azurerm_subnet" "postgres" {
  count = var.features.postgres ? 1 : 0

  name                 = "snet-postgres"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [cidrsubnet(var.address_space, 4, 1)]

  delegation {
    name = "postgres"

    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

locals {
  # Each service that is reached through a private endpoint.
  private_endpoints = merge(
    { key_vault = { id = azurerm_key_vault.app.id, subresource = "vault", zone = "privatelink.vaultcore.azure.net" } },
    var.features.storage ? {
      storage_blob = { id = azurerm_storage_account.this[0].id, subresource = "blob", zone = "privatelink.blob.core.windows.net" }
      storage_dfs  = { id = azurerm_storage_account.this[0].id, subresource = "dfs", zone = "privatelink.dfs.core.windows.net" }
    } : {},
    var.features.redis ? {
      redis = { id = azurerm_managed_redis.this[0].id, subresource = "redisEnterprise", zone = "privatelink.redis.azure.net" }
    } : {},
    var.features.document_intelligence ? {
      document_intelligence = { id = azurerm_cognitive_account.document_intelligence[0].id, subresource = "account", zone = "privatelink.cognitiveservices.azure.com" }
    } : {},
    var.features.service_bus ? {
      service_bus = { id = azurerm_servicebus_namespace.this[0].id, subresource = "namespace", zone = "privatelink.servicebus.windows.net" }
    } : {},
    var.features.search ? {
      search = { id = azurerm_search_service.this[0].id, subresource = "searchService", zone = "privatelink.search.windows.net" }
    } : {},
  )

  private_dns_zones = merge(
    { for service, endpoint in local.private_endpoints : service => endpoint.zone },
    var.features.postgres ? { postgres = "${local.prefix}.private.postgres.database.azure.com" } : {},
  )
}

resource "azurerm_private_dns_zone" "this" {
  for_each = local.private_dns_zones

  name                = each.value
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = local.private_dns_zones

  name                = "link-${replace(each.key, "_", "-")}"
  private_dns_zone_id = azurerm_private_dns_zone.this[each.key].id
  virtual_network_id  = azurerm_virtual_network.this.id
  tags                = local.tags
}

resource "azurerm_private_endpoint" "this" {
  for_each = local.private_endpoints

  name                = "pe-${local.prefix}-${replace(each.key, "_", "-")}"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  subnet_id           = azurerm_subnet.private_endpoints.id
  tags                = local.tags

  private_service_connection {
    name                           = each.key
    private_connection_resource_id = each.value.id
    subresource_names              = [each.value.subresource]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [azurerm_private_dns_zone.this[each.key].id]
  }
}
