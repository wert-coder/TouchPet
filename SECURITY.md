# Security policy

## Supported versions

| Version | Supported |
| --- | --- |
| 0.3.x | Yes |
| 0.2.x and earlier | No |

## Reporting a vulnerability

Please report security issues privately through GitHub's
[private vulnerability reporting](https://github.com/wert-coder/TouchPet/security/advisories/new)
rather than opening a public issue.

Include the TouchPet version, macOS version, Mac model, and the smallest
reproduction you can. You should get a response within a few days.

## Scope

TouchPet is a local menu bar app. It has no network access, telemetry,
accounts, or third-party runtime dependencies. It reads and writes one JSON
state file under `~/Library/Application Support/TouchPet/`. The optional
Escape keycap uses synthetic keyboard events and requires Accessibility
permission.

The app uses private Touch Bar APIs (`DFRFoundation`) to own the bar's app
region. Those APIs are not a security boundary, but crashes or symbol
failures are still worth reporting.
