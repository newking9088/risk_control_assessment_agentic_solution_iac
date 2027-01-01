# Test against a stand-in for Azure

Status: accepted, December 31, 2026

## Context

A real plan needs a subscription and a sign-in. A public repository has neither, and its visitors should not need them.

## Options

| Option | Result |
|---|---|
| Apply to a test subscription on each change | The strongest proof. It costs money, takes long, and needs credentials in CI |
| Check only the syntax | Free, but it misses an open firewall or a missing role |
| **Terraform tests with a mock provider, plus lint and a configuration scan** | Chosen |

## Decision

`uv run scripts/check.py` runs everything in containers with pinned versions. CI runs the same command.

## Consequences

- Anyone can run every check for free, on any system with Docker.
- A mock accepts values that Azure would refuse, such as a name already in use or a size that a region lacks. Until [issue #48](https://github.com/newking9088/risk_control_assessment_agentic_solution_iac/issues/48) is done, the code is validated but never applied.
