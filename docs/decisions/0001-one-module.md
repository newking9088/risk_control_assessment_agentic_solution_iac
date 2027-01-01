# Use one module for every environment

Status: accepted. Written down on December 31, 2026.

## Context

The four environments were four copies of the same code. A fix had to be made four times, and nothing showed when one was missed.

## Options

| Option | Result |
|---|---|
| A copy for each environment | Each can differ, and over time each does |
| One folder with Terraform workspaces | One copy, but all environments share one state location and one sign-in |
| **One module, and a small folder for each environment** | Chosen |

## Decision

`infrastructure/modules/platform` holds all resources. Each environment has its own state and a `config.auto.tfvars`, which is the only file that may differ.

## Consequences

- A change reaches every environment, so apply it to development first and read each plan.
- A check fails if the other files differ between environments.
