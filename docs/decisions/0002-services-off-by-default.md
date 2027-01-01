# Start with every service off

Status: accepted. Written down on December 31, 2026.

## Context

The module can create eleven optional services. Several cost money every hour, even when idle, and each one is something to protect.

## Options

| Option | Result |
|---|---|
| Everything on | Complete from the first day, with the largest bill and the most to secure |
| A separate module for each service | Flexible, but each product must connect the network, roles, and logs itself |
| **One switch for each service, all off** | Chosen |

## Decision

A new environment gets a network, private DNS, and one Key Vault. Each other service is turned on by name. Its private endpoint, secrets, roles, and logs come with it.

## Consequences

- The first plan is short enough to read.
- Some services depend on others. The module refuses Synapse without storage, and a test covers it.
- Turning on customer-managed keys after PostgreSQL exists replaces the database, so the order matters. See [Deploying](../deploying.md).
