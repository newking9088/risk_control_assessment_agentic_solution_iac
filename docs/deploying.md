# Deploying

Nobody has run these steps against a real subscription. Start with `dev` and read each plan before you apply it. The services cost money from the moment they exist.

## Before you start

You need an Azure subscription, the Azure CLI, and Terraform 1.9 or later. Your account needs the `Owner` role on the subscription, or `Contributor` with `Role Based Access Control Administrator`, because the code assigns roles.

## Store the state

The state holds secrets. Keep it in a private storage account that only the deployment identity can read.

1. Create a storage account and a container for the state, with public blob access off and versioning on.
2. Create `backend.hcl` in the environment's folder. Git ignores this file.

   ```hcl
   resource_group_name  = "rg-terraform-state"
   storage_account_name = "<your state account>"
   container_name       = "tfstate"
   key                  = "rca/dev.tfstate"
   use_azuread_auth     = true
   ```

## Set the values

In `infrastructure/dev/config.auto.tfvars`:

1. Replace `allowed_ip_ranges` with the public range you deploy from. `203.0.113.0/24` is reserved for documentation and matches nobody.
2. Replace the placeholder object IDs with ones from your Entra ID tenant.
3. Leave every feature off for the first run.

## Plan and apply

```bash
az login
export ARM_SUBSCRIPTION_ID=<your subscription>
cd infrastructure/dev
terraform init -backend-config=backend.hcl
terraform plan -out=dev.tfplan
terraform apply dev.tfplan
```

New role assignments can take a few minutes to work. If writing a secret or a key is refused on the first run, wait and apply again.

## Turn on services

Turn on `customer_managed_keys` and `diagnostic_logging` first. Adding a customer-managed key to PostgreSQL later replaces the server and its data. Then turn on one service at a time, and read each plan.

## Deploy from GitHub Actions

There is no deployment workflow, because there is no subscription to test one with. If you add one, sign in with [OpenID Connect](https://learn.microsoft.com/azure/developer/github/connect-from-azure-openid-connect) so that no Azure password is stored in GitHub, and use one GitHub environment for each Azure environment, with a required reviewer for `prod`.

## Remove an environment

The Key Vaults and the application database have `prevent_destroy` set, so `terraform destroy` stops with an error. Remove that setting on purpose first. Deleted vaults stay recoverable for 90 days and keep their names.
