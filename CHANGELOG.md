# Changelog

Changes you would notice as someone who uses this code. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- Tests that run against a stand-in for Azure, and one script that runs every check without an account.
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
