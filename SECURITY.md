# Security policy

## Report a vulnerability

Do not open a public issue. Contact the repository owner privately. If the **Security** tab offers **Report a vulnerability**, use that.

Include the commit, the steps to reproduce the problem, and what an attacker could do with it.

This project is maintained on a best-effort basis, with no promised response time.

## Checks

| Check | When it runs | Blocks a merge |
|---|---|---|
| Configuration scan, high and critical | Every change | Yes |
| Placeholder check for addresses and IDs | Every change | Yes |
| Committed secrets | Every change, and the whole history weekly | Yes |

## Supported versions

Only the current `main` receives fixes.
