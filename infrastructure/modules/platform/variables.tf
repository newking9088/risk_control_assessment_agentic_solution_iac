variable "name" {
  type        = string
  description = "Short product name, used as the start of every resource name."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,7}$", var.name))
    error_message = "Use 2 to 8 lowercase letters and digits, starting with a letter. Storage and Key Vault names have a 24 character limit."
  }
}

variable "environment" {
  type        = string
  description = "Environment name."

  validation {
    condition     = contains(["dev", "qa", "stage", "prod"], var.environment)
    error_message = "Use dev, qa, stage, or prod."
  }
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "address_space" {
  type        = string
  description = "Private address range of the virtual network. A /20 is split into /24 subnets."

  validation {
    condition     = can(cidrhost(var.address_space, 0)) && endswith(var.address_space, "/20")
    error_message = "Use a /20 range, such as 10.20.0.0/20."
  }
}

variable "allowed_ip_ranges" {
  type        = list(string)
  description = "Public ranges that may reach the services that have a firewall, for example an office or a build runner."
  default     = []

  validation {
    condition     = !contains(var.allowed_ip_ranges, "0.0.0.0/0")
    error_message = "Opening the firewall to every address is not allowed."
  }
}

variable "admin_object_ids" {
  type        = map(string)
  description = "People or groups that manage secrets: a label and an Entra ID object ID."
  default     = {}
}

variable "workload_object_id" {
  type        = string
  description = "Entra ID object ID of the identity the application runs as. It can read secrets, and use the data in the services that are turned on."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Extra tags for every resource."
  default     = {}
}

variable "features" {
  description = "Optional services. Everything is off by default. The application Key Vault is always created."
  type = object({
    customer_managed_keys = optional(bool, false)
    diagnostic_logging    = optional(bool, false)
    storage               = optional(bool, false)
    redis                 = optional(bool, false)
    postgres              = optional(bool, false)
    document_intelligence = optional(bool, false)
    service_bus           = optional(bool, false)
    search                = optional(bool, false)
    databricks            = optional(bool, false)
    data_factory          = optional(bool, false)
    synapse               = optional(bool, false)
  })
  default = {}

  validation {
    condition     = !var.features.synapse || var.features.storage
    error_message = "Synapse keeps its data in the storage account, so turn on storage too."
  }
}
