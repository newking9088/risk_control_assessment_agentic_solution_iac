# Risk and control assessment: Azure infrastructure

Terraform for the Azure services behind the [risk and control assessment platform](https://github.com/newking9088/risk_control_assessment_agentic_solution): one shared module, four environments, and a switch for each optional service.

![The application reaches the Key Vault and the data services through private endpoints in a virtual network](docs/diagrams/architecture.svg)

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

## Try it

You need [uv](https://docs.astral.sh/uv/) and Docker. You do not need an Azure account.

```bash
git clone https://github.com/newking9088/risk_control_assessment_agentic_solution_iac.git
cd risk_control_assessment_agentic_solution_iac
uv run scripts/check.py
```

It checks the format, validates the module and all four environments, runs the tests, lints, looks for high and critical configuration problems, and confirms that the examples hold only placeholders.

To use it for real, read [Deploying](docs/deploying.md) first.

## Layout

```text
infrastructure/
  modules/platform/      the shared module and its tests
  dev/ qa/ stage/ prod/  the same code, with different settings in config.auto.tfvars
scripts/                 the checks that CI runs
docs/                    architecture, decisions, deployment, and workflow
```

## Limits

- The application's Kubernetes cluster is not created here. Connect it to the network this code creates.
- Terraform writes passwords and connection strings to the Key Vault, so they are also in the Terraform state. Restrict who can read the state.
- PostgreSQL and storage still use a password and a connection string. The other services accept only the application's identity.
- Each environment has one region. There is no failover.

## Learn more

- [Architecture](docs/architecture.md): what is created, and how the application gets in
- [Decision records](docs/decisions/README.md): why one module, why everything starts off, and other choices
- [Deploying](docs/deploying.md): state, sign-in, and the order to turn services on
- [How I run this repository](docs/how-i-work.md), [Releasing](docs/releasing.md), and the [project board](https://github.com/users/newking9088/projects/6)

## Where things live

| Repository | Holds |
|---|---|
| [Application](https://github.com/newking9088/risk_control_assessment_agentic_solution) | The pages, the backend, the sign-in service, and the demo. Its releases publish the container images |
| This repository | The Azure services that the application uses |
| [GitOps](https://github.com/newking9088/risk_control_assessment_agentic_solution_gitops) | Helm charts and the Argo CD settings that deploy the application to a cluster |

See [Contributing](CONTRIBUTING.md), the [security policy](SECURITY.md), and the [changelog](CHANGELOG.md). Licensed under [Apache 2.0](LICENSE).
