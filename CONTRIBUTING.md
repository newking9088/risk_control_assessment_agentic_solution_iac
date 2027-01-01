# Contributing

Use only placeholder values, in code, issues, tests, and screenshots: no real IDs, addresses, or names. Never add employer material. Report security problems privately, as described in the [security policy](SECURITY.md).

## Before you start

- Ask questions in [Discussions](../../discussions).
- A small fix, such as a typo or an obvious bug, can go straight to a pull request.
- For a substantial change or a new provider, open an issue and agree on the approach first.
- If someone else opened the issue, comment on it before you start, so that two people do not do the same work.

## How work moves

1. Open an [issue](../../issues) with the bug or feature template. Say how you will know it works.
2. A maintainer labels it and adds it to the project board.
3. Create a short-lived branch from the current `main`, named with the issue number and a short name, such as `12-add-failover`.
4. Open a draft [pull request](../../pulls) and fill in the template.
5. When [CI](../../actions) passes and you have reviewed your own diff, mark it ready for review.
6. A maintainer reviews it and merges it, and the branch is deleted. See [How I run this repository](docs/how-i-work.md).
7. Changes reach users in a [release](../../releases). See [Releasing](docs/releasing.md).

## Link a pull request to its issue

- Use `Closes`, `Fixes`, or `Resolves` in the description, followed by the issue number: `Closes #2`.
- Repeat the keyword for each issue: `Closes #2, closes #3`.
- For partial work, write `Refs #2`, which links without closing.

## Set up

You need [uv](https://docs.astral.sh/uv/) and Docker. To run the same checks as CI:

```bash
uv run scripts/check.py
```

## What a good change includes

- One self-contained change, small enough to review in one sitting.
- A test in `infrastructure/modules/platform/tests/` that fails without the change.
- The same change in all four environments, if it touches more than settings.
- Updated docs, and a [decision record](docs/decisions/README.md) if you change how the project is designed.
- A line under `Unreleased` in [CHANGELOG.md](CHANGELOG.md), if someone using the code would notice.
- A short commit message that starts with a verb, such as `Add a private endpoint for search`.

## Labels

| Label | Used for |
|---|---|
| `bug` | Something does not work as documented |
| `enhancement` | A new feature or an improvement |
| `security` | Safety, privacy, or access control |
| `documentation` | Docs only |
