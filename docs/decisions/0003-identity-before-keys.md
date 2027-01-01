# Sign in with an identity where the service allows it

Status: accepted, December 31, 2026

## Context

A key works for anyone who has it, until someone changes it. Redis, Service Bus, AI Search, and Document Intelligence can refuse keys and accept only an Entra ID identity.

## Options

| Option | Result |
|---|---|
| Keys in the Key Vault for everything | One way to sign in. A leaked key gives access, and the keys are also in the Terraform state |
| Identity for everything | No shared passwords. Needs changes in how the application reaches PostgreSQL and storage |
| **Identity where keys can be turned off without changing the application's database and file code** | Chosen |

## Decision

Those four services accept only identities. The application gets roles that let it use the data, on the smallest scope that works: the queue, not the whole Service Bus. PostgreSQL and storage still use secrets from the Key Vault.

## Consequences

- A test lists the exact roles, so a broader one can't be added unnoticed.
- The application must request a token for these services. Code that expects a key will fail.
- Moving PostgreSQL and storage to identities is the next step.
