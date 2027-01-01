data "azurerm_client_config" "current" {}

locals {
  prefix = "${var.name}-${var.environment}"

  # Set on every resource, and checked by the tests.
  tags = merge(var.tags, {
    product     = var.name
    environment = var.environment
    managed_by  = "terraform"
  })
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.prefix}"
  location = var.location
  tags     = local.tags
}

# Some names must be unique across all of Azure.
resource "random_string" "suffix" {
  length  = 5
  special = false
  upper   = false
}
