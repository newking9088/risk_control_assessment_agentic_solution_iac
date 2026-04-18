# =============================================================================
# keyvault.tf — Application Key Vault (MANDATORY).
#
# This vault is always deployed regardless of enabled_modules.
# It is the single secret store: every other module writes its connection
# strings and keys here via the key-vault-secret module.
#
# Placeholders in this file:
#   __TFE_HOSTNAME__       — Terraform Enterprise registry hostname
#   __TFE_ORG__            — Terraform Enterprise organization
#   __SPM_OBJECT_ID__      — Deployment service principal Azure AD object ID
#   __AKS_SPM_OBJECT_ID__  — AKS cluster service principal Azure AD object ID
#   __ORG_PUBLIC_IP_CIDR__ — Org egress CIDR, e.g. 203.0.113.0/24
# =============================================================================

# =============================================================================
# Application Key Vault
# =============================================================================
module "keyvault" {
  source  = "__TFE_HOSTNAME__/__TFE_ORG__/keyvault/azurerm"
  version = "12.0.3-3-1.7"

  # Mandatory module — always create exactly one vault instance.
  for_each = toset(["app_keyvault"])

  name                = var.__platform.environment_details.user_parameters.naming_service.security.keyvault_name
  location            = data.azurerm_resource_group.app_env_resource_group.location
  resource_group_name = data.azurerm_resource_group.app_env_resource_group.name
  tenant_id           = var.__platform.environment_details.system_parameters.TENANT_ID
  sku_name            = "standard"

  # Prevent accidental permanent deletion of the vault and all its secrets.
  purge_protection_enabled = true

  # TFE team instance is required by the module for registry authentication at plan time.
  tfe_hostname = var.__platform.environment_details.system_parameters.TFE_TEAM.team_instance

  network_acls = {
    bypass         : "AzureServices"
    default_action : "Deny"
    # Allow org egress traffic and AKS nodes to reach the vault.
    ip_rules                   : ["__ORG_PUBLIC_IP_CIDR__"]
    virtual_network_subnet_ids : [var.aks_subnet_id]
  }

  # Inline policies for the two platform service principals.
  # Human admin policies are managed below via the access-policy module
  # to keep this block stable and avoid unnecessary plan diffs when admins change.
  access_policies = [
    {
      # Deployment SPM: full permissions required for CI/CD secret writes.
      object_id               : "__SPM_OBJECT_ID__"
      key_permissions         : ["Backup", "Create", "Delete", "Get", "List", "Purge", "Recover", "Restore", "Update"]
      secret_permissions      : ["Backup", "Delete", "Get", "List", "Purge", "Recover", "Restore", "Set"]
      certificate_permissions : ["Backup", "Create", "Delete", "Get", "Import", "List", "Purge", "Recover", "Restore", "Update"]
    },
    {
      # AKS SPM: read-only at pod runtime via CSI secrets driver.
      object_id               : "__AKS_SPM_OBJECT_ID__"
      key_permissions         : ["Backup", "Create", "Delete", "Get", "List", "Purge", "Recover", "Restore", "Update"]
      secret_permissions      : ["Backup", "Delete", "Get", "List", "Purge", "Recover", "Restore", "Set"]
      certificate_permissions : ["Backup", "Create", "Delete", "Get", "Import", "List", "Purge", "Recover", "Restore", "Update"]
    },
  ]

  tags = local.tags
}

# =============================================================================
# Application Key Vault — Admin Access Policies
# =============================================================================
# Creates one access policy per admin per vault instance.
# Admin entries come from var.keyvault_admins_app (set in config.auto.tfvars).
module "access_policies_app_keyvault_admins" {
  source  = "__TFE_HOSTNAME__/__TFE_ORG__/keyvault-access-policy/azurerm"
  version = "12.0.0-3-1.7"

  # Cross-product of admin names and vault keys (only one vault, but kept
  # generic in case a second vault is added later without changing the pattern).
  for_each = {
    for pair in setproduct(keys(var.keyvault_admins_app), keys(module.keyvault)) :
    format("%s_%s", pair[0], pair[1]) => {
      admin_name : pair[0]
      vault_key  : pair[1]
    }
  }

  key_vault_id = module.keyvault[each.value.vault_key].id
  tenant_id    = var.__platform.environment_details.system_parameters.TENANT_ID
  object_id    = var.keyvault_admins_app[each.value.admin_name]

  key_permissions         : ["Backup", "Create", "Delete", "Get", "List", "Purge", "Recover", "Restore", "Update"]
  secret_permissions      : ["Backup", "Delete", "Get", "List", "Purge", "Recover", "Restore", "Set"]
  certificate_permissions : ["Backup", "Create", "Delete", "Get", "Import", "List", "Purge", "Recover", "Restore", "Update"]
}

# =============================================================================
# Diagnostic Settings — Application Key Vault
# =============================================================================
module "diagnostic_settings_app_keyvault" {
  source  = "__TFE_HOSTNAME__/__TFE_ORG__/monitor-diagnostic-setting/azurerm"
  version = "4.1.1-3-1.7"

  # Only created when diagnostic_logging is enabled.
  for_each = var.enabled_modules.diagnostic_logging ? module.keyvault : {}

  name                       = format("m-diag-%s", each.value.name)
  target_resource_id         = each.value.id
  log_analytics_workspace_id = module.log_analytics_workspace["diag"].id

  enabled_log = [
    { category : "AuditEvent",                  enabled : true },
    { category : "AzurePolicyEvaluationDetails", enabled : true },
  ]
}

# =============================================================================
# Outputs
# =============================================================================
output "outputs_keyvault" {
  description = "Application Key Vault outputs."
  value = {
    keyvault : { for i, p in module.keyvault : i => {
      id        : p.id
      name      : p.name
      vault_uri : p.vault_uri
    }}
  }
}
