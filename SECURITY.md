# Security Policy

## Supported versions

| Version | Supported |
| ------- | --------- |
| 1.0.x   | ✅        |

## Reporting a vulnerability

Please **do not** open a public issue for security problems.

Use GitHub's private vulnerability reporting:

1. Go to <https://github.com/DGxg9420/portscan/security/advisories/new>.
2. Describe the issue, affected versions, reproduction steps and impact.
3. If possible, include a minimal proof of concept.

You can expect an acknowledgement within 72 hours and a status update within
seven days. Once a fix is ready we will publish a GitHub Security Advisory and,
when appropriate, a patch release.

## Scope

In scope:

- Flutter/Dart code in this repository
- Export, history and settings handling
- Platform configuration that weakens security unexpectedly
- Dependency vulnerabilities that affect the shipped app

Out of scope:

- Scanning results themselves (a closed port or a missing CORS header is not a
  vulnerability in PortScan)
- Social engineering
- Denial of service through intentionally extreme local scan settings

## Safe harbour

We will not pursue legal action against researchers who act in good faith,
avoid privacy violations and data destruction, and give us reasonable time to
fix the issue before public disclosure.
