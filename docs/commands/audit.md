# mage audit

Show the security advisories of the installed packages, or let composer stop blocking them.

```bash
mage audit
mage audit --format=summary
mage audit --ignore
```

Without `--ignore`, it runs `composer audit`, and further arguments go to composer.

## Ignoring the advisories of the installed packages

Composer [blocks packages with security advisories](https://getcomposer.org/doc/06-config.md#block) on install and update, and every Magento release has them.
`mage audit --ignore` adds the advisories of the installed packages to `composer.json` by their ID, so composer stops blocking them, while every new advisory still blocks.
They are only ignored for blocking, so `composer audit` still reports them.
It requires [jq](https://jqlang.org/).

[`mage create`](create.md#security-advisories) does this for a new project.
Run it again when an update is blocked by an advisory of a package you already have, which happens once a new advisory is published for it.

When the update itself brings a package with an advisory, the installed packages do not have it yet.
Update without blocking first, then ignore what it installed:

```bash
mage upd --no-blocking
mage audit --ignore
```

Use `--no-security-blocking` with composer 2.9 and 2.10.
Unlike `mage audit --ignore`, these also skip blocking malware and abandoned packages, for that one update.

## What it writes

It writes the IDs to `policy.advisories.ignore-id` for composer 2.10 and up, and to `audit.ignore` for composer 2.9:

```json
"config": {
    "policy": {
        "advisories": {
            "ignore-id": {
                "PKSA-f9j7-4qg7-xnh7": { "reason": "Ignored by mage on 2026-12-14", "on-audit": false }
            }
        }
    },
    "audit": {
        "ignore": {
            "PKSA-f9j7-4qg7-xnh7": { "reason": "Ignored by mage on 2026-12-14", "apply": "block" }
        }
    }
}
```

Each run syncs the list with the installed packages.
An advisory an update fixed is dropped, as long as its reason starts with `Ignored by mage`.
The IDs you added yourself, with another reason or none, are left as they are.
A list of your own becomes a map with the same meaning, as the ignored IDs need one: `null` values in `ignore-id`, and `{ "apply": "all" }` in `audit.ignore`, whose schema has no `null`.
When the audit can not be read, it changes nothing.
