# Architecture

One Terraform module describes one environment. Development, test, staging, and production call the same module with different settings.

![The application reaches the Key Vault and the data services through private endpoints in a virtual network](diagrams/architecture.svg)

## How the application gets in

1. It runs as one Entra ID identity, set in `workload_object_id`.
2. It finds each service by its private address. The public firewalls refuse every network that is not in `allowed_ip_ranges`.
3. It reads connection details from the Key Vault.
4. For services that do not accept keys, its identity has a role on that service.

| Service | How the application signs in | What it may do |
|---|---|---|
| Key Vault | Identity | Read secrets |
| PostgreSQL | User name and password, from the Key Vault | Everything in the database. Create narrower users before real use |
| Storage | Connection string, from the Key Vault | Everything in the account |
| Redis | Identity | Read and write the cache |
| Document Intelligence | Identity | Send files and read the results |
| Service Bus | Identity | Send and receive on the `jobs` queue |
| AI Search | Identity | Read and write entries, not change the index |

Without `workload_object_id`, no role is created.

## Files in `infrastructure/modules/platform`

| File | Creates |
|---|---|
| `main.tf`, `network.tf` | The resource group, network, private endpoints, and private DNS |
| `key_vault.tf` | The application Key Vault and its secrets |
| `access.tf` | The application's roles on the other services |
| `data.tf` | Storage, PostgreSQL, and Redis |
| `services.tf` | Document Intelligence, Service Bus, and AI Search |
| `analytics.tf` | Databricks, Data Factory, and Synapse |
| `encryption.tf`, `monitoring.tf` | The customer-managed key and the logs |

## What is not covered

| Need | State |
|---|---|
| Proof that it applies | [Issue #48](https://github.com/newking9088/risk_control_assessment_agentic_solution_iac/issues/48) |
| The application's cluster | Not created here. Connect it to this network |
| A second region | None. Storage is copied to another region, but nothing fails over |
| Secrets outside the state | Terraform writes the secrets, so its state holds them. Restrict who can read it |
