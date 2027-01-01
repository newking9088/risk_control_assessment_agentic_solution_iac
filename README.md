# Risk and control assessment: Azure infrastructure

Terraform for the Azure services behind the [risk and control assessment platform](https://github.com/newking9088/risk_control_assessment_agentic_solution): one shared module, four environments, and a switch for each optional service.

**Status:** the code is formatted, validated, tested against a stand-in for Azure, linted, and scanned. It was never applied to an Azure subscription, so costs, quotas, and regional limits are not tested. Every address, ID, and name is a placeholder.

## What it creates

The resource group, network, private DNS, and application Key Vault are always created. Everything else is off until you turn it on in the environment's `config.auto.tfvars`.

| Feature | Creates |
|---|---|
| `customer_managed_keys` | A second Key Vault with a rotating key. Storage, PostgreSQL, Document Intelligence, Service Bus, and Data Factory use it |
| `diagnostic_logging` | A Log Analytics workspace, and all logs from the vaults, blob storage, PostgreSQL, Document Intelligence, Service Bus, and search |
| `storage` | A storage account and a private `documents` container |
| `postgres` | PostgreSQL 16 with `pgvector`, inside the network |
| `redis` | Azure Managed Redis |
| `document_intelligence` | Document Intelligence, to read uploaded files |
| `service_bus` | A Service Bus namespace and a `jobs` queue |
| `search` | Azure AI Search |
| `databricks` | A Databricks workspace inside the network, with no public addresses |
| `data_factory` | A Data Factory with a managed network |
| `synapse` | A Synapse workspace and a Spark pool. Needs `storage` |

```mermaid
flowchart LR
    app["Application<br/>(own cluster)"] -->|reads secrets| kv["Key Vault"]
    app -->|private endpoints| svc["Storage, Redis, search,<br/>Service Bus, Document Intelligence"]
    app -->|private network| db[("PostgreSQL")]
    tf["Terraform"] -->|creates| svc
    tf -->|creates| db
    tf -->|writes connection details| kv
    svc -.->|logs| log["Log Analytics"]
    db -.->|logs| log
```

## Design choices

| Choice | Instead of | Why |
|---|---|---|
| One module that every environment calls | A copy of the code in each environment | A fix reaches all four, and only the settings can differ |
| Services off by default | Everything on | A new product starts with a small bill and a small attack surface |
| Firewalls deny by default, with private endpoints | Public endpoints with keys | A leaked secret is not enough to reach the data |
| Entra ID roles on the Key Vault | Vault access policies | The application can read secrets and nothing else, and access is reviewed in one place |
| Tests against a stand-in for Azure | Checks that need an account | Anyone can run them for free, and a pull request needs no cloud credentials |

## Try it

You need Docker, Python 3, and Bash. You do not need an Azure account.

```bash
scripts/check.sh
```

It checks the format, validates the module and all four environments, runs the tests, lints, looks for high and critical configuration problems, and confirms that the examples hold only placeholders.

To use it for real, read [Deploying](docs/deploying.md) first.

## Layout

```text
infrastructure/
  modules/platform/      the shared module and its tests
  dev/ qa/ stage/ prod/  the same code, with different settings in config.auto.tfvars
scripts/                 the checks that CI runs
docs/deploying.md        state, sign-in, and the order to turn services on
```

## Limits

- The application's Kubernetes cluster is not created here. Connect it to the network this code creates.
- Terraform writes passwords and connection strings to the Key Vault, so they are also in the Terraform state. Restrict who can read the state.
- Redis, Service Bus, search, and Document Intelligence accept only Entra ID sign-in, and there are no keys for them in the Key Vault. The application needs roles on those services, which this code does not assign.
- Each environment has one region. There is no failover.

## Related repositories

| Repository | Holds |
|---|---|
| [risk_control_assessment_agentic_solution](https://github.com/newking9088/risk_control_assessment_agentic_solution) | The application |
| [risk_control_assessment_agentic_solution_gitops](https://github.com/newking9088/risk_control_assessment_agentic_solution_gitops) | Its Kubernetes deployment |

See [Contributing](CONTRIBUTING.md), the [security policy](SECURITY.md), and the [changelog](CHANGELOG.md). Licensed under [Apache 2.0](LICENSE).
