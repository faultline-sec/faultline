# Security policy

Faultline is a static site (GitHub Pages) plus public challenge content. It has no accounts, no server and no
tracking: progress lives only in your browser's localStorage and leaves it only when you export it yourself.

## Reporting a vulnerability in the site or tooling

Please report privately through GitHub: **Security → Report a vulnerability** on
https://github.com/faultline-sec/faultline/security. Do not open a public issue for a vulnerability.

In scope: the site (https://faultline-sec.github.io/faultline/), its build and test scripts, the CI workflows and
the progress export/import format. We aim to acknowledge reports within 7 days.

## Not vulnerabilities

The Solidity contracts in `puzzles/`, `campaign/`, `blitz/`, `patch/` and `benchmark/` are **deliberately vulnerable**
teaching material. Never deploy them. A bug in a challenge's explanation, hint or answer lines is a content correction:
use the "Correction" issue template.

## Hardening in place

- Strict Content-Security-Policy (as a meta tag, since GitHub Pages cannot set headers): inline scripts are allowed
  by SHA-256 hash only, everything else is same-origin, no plugins, no forms, no base-URI changes.
- No third-party scripts, fonts, analytics or network requests at runtime.
- Imported progress files are validated key by key; malformed entries are skipped.
- Browser tests (`npm test`) check the policy, that nothing loads from other origins, and the import validation.
