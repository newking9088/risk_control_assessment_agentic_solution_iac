# Changelog

Changes you would notice as someone who uses this code. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.1.0] - 2026-12-31

### Added

- Tests that run against a stand-in for Azure, and `uv run scripts/check.py`, which runs every check on Windows, macOS, and Linux without an account.
- Roles for the application on Redis, Service Bus, search, and Document Intelligence, which do not accept keys.
- Architecture, decision records, and the release process.
- A check that the examples hold only placeholder addresses and IDs.
- Private endpoints for every service that supports them, and Entra ID roles on the Key Vaults.

### Changed

- One shared module replaces four copies of the code. It uses only public providers.
- Azure Managed Redis replaces Azure Cache for Redis, which Azure is retiring.
- Settings are plain variables. `enabled_modules` is now `features`, with shorter names.
- Redis, Service Bus, search, and Document Intelligence accept only Entra ID sign-in. Their keys are no longer written to the Key Vault.

### Removed

- Workflows that needed private runners, shared workflows, or cloud credentials.
- The virtual cluster settings, the Databricks user list, the Synapse SQL pool, and the empty policy folder.
