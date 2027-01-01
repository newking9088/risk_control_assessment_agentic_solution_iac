terraform {
  required_version = ">= 1.9"

  # The storage account for the state is given at init time. See docs/deploying.md.
  backend "azurerm" {}

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9"
    }
  }
}

provider "azurerm" {
  storage_use_azuread = true

  features {
    key_vault {
      purge_soft_delete_on_destroy = false
    }
  }
}

module "platform" {
  source = "../modules/platform"

  name               = var.name
  environment        = var.environment
  location           = var.location
  address_space      = var.address_space
  allowed_ip_ranges  = var.allowed_ip_ranges
  admin_object_ids   = var.admin_object_ids
  workload_object_id = var.workload_object_id
  features           = var.features
}

output "platform" {
  description = "Names and addresses the application's deployment needs. It holds no secret values."
  value       = module.platform
}
