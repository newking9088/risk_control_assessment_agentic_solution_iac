# =============================================================================
# main.tf — Locals, resource group data source, and subnet lookups.
#
# This file wires the platform context (__platform) into usable locals
# that every other module in this root references.
# =============================================================================

# =============================================================================
# Locals
# =============================================================================
locals {
  # ── Tags ────────────────────────────────────────────────────────────────────
  # All tags flow from the platform variable to satisfy compliance policy.
  # Never hard-code tag values here.
  tags = {
    org-log                : var.__platform.environment_details.system_parameters.TAGS["org-log"]
    org-solution           : var.__platform.environment_details.system_parameters.TAGS["org-solution"]
    org-appid              : var.__platform.environment_details.system_parameters.TAGS["org-appid"]
    org-solutionexposure   : var.__platform.environment_details.system_parameters.TAGS["org-solutionexposure"]
    org-serviceoffering    : var.__platform.environment_details.system_parameters.TAGS["org-serviceoffering"]
    org-environment        : var.__platform.environment_details.system_parameters.TAGS["org-environment"]
    org-owner              : var.__platform.environment_details.system_parameters.TAGS["org-owner"]
    org-appfield           : var.__platform.environment_details.system_parameters.TAGS["org-appfield"]
    org-envid              : var.__platform.environment_details.system_parameters.TAGS["org-envid"]
    org-tariff             : var.__platform.environment_details.system_parameters.TAGS["org-tariff"]
    org-grid               : var.__platform.environment_details.system_parameters.TAGS["org-grid"]
    org-environmenttype    : var.__platform.environment_details.system_parameters.TAGS["org-environmenttype"]
    org-deployedby         : var.__platform.environment_details.system_parameters.TAGS["org-deployedby"]
    org-dataclassification : var.__platform.environment_details.system_parameters.TAGS["org-dataclassification"]
  }

  # ── VNET Resource Group ──────────────────────────────────────────────────────
  # Platform convention: the VNET lives in a shared "AGP-BASE" resource group.
  # Derive it by replacing the "-INT-" segment in the environment RG name.
  vnet_resource_group_name = replace(
    var.__platform.environment_details.user_parameters.naming_service.network.vnet_name,
    "-INT-",
    "-AGP-BASE-"
  )

  # ── Subnet Map ───────────────────────────────────────────────────────────────
  # __platform.subnets is a list of colon-delimited "arm_id:subnet_name" strings.
  # Parse into name => id so modules can reference subnets by logical name:
  #   data.azurerm_subnet.subnet["my_subnet_name"].id
  subnets = {
    for entry in var.__platform.subnets :
    split(":", entry)[1] => split(":", entry)[0]
  }
}

# =============================================================================
# Data Sources
# =============================================================================

# Current Azure client context — exposes tenant_id and object_id at plan time.
data "azurerm_client_config" "current" {}

# The environment resource group that all resources in this root are deployed into.
data "azurerm_resource_group" "app_env_resource_group" {
  name = var.__platform.environment_resource_groups
}

# Dynamic subnet lookup — one data source per subnet in __platform.subnets.
# Subnets live in the shared VNET resource group, not the app RG.
data "azurerm_subnet" "subnet" {
  for_each             = local.subnets
  name                 = each.key
  virtual_network_name = var.__platform.environment_details.user_parameters.naming_service.network.vnet_name
  resource_group_name  = local.vnet_resource_group_name
}
