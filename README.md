# salt.deploy

The **deployment** half of the salt offchain-asset receipt vault: the concrete
`SaltReceiptVault`, `SaltReceipt`, their beacons and the
`SaltOffchainAssetReceiptVaultAuthorizerV1`, the authorizer clone and the
`salt-token-tsalt` proxy, the rolling `src/generated/candidate/` snapshot of their
deterministic deploy records, the pin libs over those records, the frozen
per-release snapshots under `src/generated/<tag>/`, the deploy script and the
Safe bundle scripts under `script/`.

The **library** half — the receipt vault, receipt and authorizer logic the
concretes extend — lives in
[`rain.vats`](https://github.com/rainlanguage/rain.vats) and is imported here as
the `rain-vats` Soldeer package. Consumers that need the deployed addresses or
codehashes depend on `salt-deploy`.

## Releases

This is a deploy repo: releases are **manual `sol-v*` tags**, not merges.

The on-chain deploy is a separate, human-dispatched step, run **before**
tagging: the `Manual sol artifacts` workflow runs `script/Deploy.sol` for one
`SaltDeploySuites` suite. Tagging then runs `rainix-tag-release`, which never
broadcasts a deploy itself; its mechanics live in rainix.

Explorer verification is its own human-dispatched workflow, `Manual sol verify`.
`Manual sol artifacts` submits source only for what its own run broadcast, and
the Zoltu deploy is idempotent, so re-dispatching it cannot repair a deploy that
landed and then failed verification. `Manual sol verify` submits for an address
that already has code and is safe to re-run.

Safe bundles are authored by the `run-script` workflow: it dry-runs a `script/`
migration against a head fork and uploads the Safe Tx Builder JSON it writes.

Nothing publishes on merge: a release bumps `[external.package].version` and
freezes the current `src/generated/candidate/` snapshot into a new
`src/generated/<tag>/` in lockstep.
