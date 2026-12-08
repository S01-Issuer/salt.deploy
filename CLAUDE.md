# CLAUDE.md

Only what a capable agent would get _wrong_ from this repo alone. Layout, dev
shells, build/test commands, dependency lists, and which command CI runs are all
discoverable and deliberately absent (rainlanguage/rainix#298).

## What this repo is

The **deploy half** of the salt offchain-asset receipt vault: the concretes,
beacons, authorizer clone and token proxy plus their deploy pins. The vault,
receipt and authorizer logic is **NOT here** — it arrives as the `rain-vats`
Soldeer dependency.

## Conventions an agent would get wrong

- `optimizer_runs = 183`: the vats vault exceeds EIP-170 at higher runs. Do not
  copy 100,000 from sibling deploy repos.
- `cbor_metadata = false`, `bytecode_hash = "none"`, solc `0.8.25`,
  `evm_version = "cancun"`. Zoltu addresses are a pure function of the bytecode,
  so any change here moves every pin.
- Pragma: concrete contracts, scripts and tests pin `=0.8.25`; libraries and
  generated files float `^0.8.25`.

<!-- REUSE-IgnoreStart -->

- Every file: `// SPDX-License-Identifier: LicenseRef-DCL-1.0` and
  `// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd`.
  No other copyright holder.

<!-- REUSE-IgnoreEnd -->

## Chain-invariant bytecode

- The beacons' initial owner and the authorizer clone's initial admin are
  resolved from `ROOT_AUTHORITY` ConfigRegistry bindings (`LibSaltConfig`), so
  the deployed code is identical on every network. Never put the salt Safe
  address, a chain id or any per-chain value into deployed bytecode or
  clone/proxy init data.
- One CloneFactory: the `rain-factory-deploy` candidate, the same one
  `rain-vats` pins via `LibCloneFactoryDeploy`. Both the authorizer clone and
  the token use it; do not reintroduce an older factory.

## Deploy-pin invariants (the hazards)

- `src/generated/`, `src/lib/LibSalt*Deploy.sol`, `src/lib/Lib*Released.sol`,
  `src/lib/LibReleasedSuites.sol` and `src/generated/LibSaltTokenProxy.sol` are
  written by `script/Build.sol`. Do not hand-edit; rerun the build.
- `src/generated/candidate/` is the rolling snapshot. `src/generated/<tag>/` is
  frozen and append-only: a release adds one, never edits or deletes one.
- `[external.package].version` is the last released version; only a release
  moves it.

## Release / deploy shape

- The on-chain deploy is a human-dispatched `Manual sol artifacts` run, done
  **before** tagging — never on merge, never part of the release workflow.
- Explorer verification is `Manual sol verify`. Re-dispatching the deploy
  verifies nothing: `--verify` submits only what that run broadcast, and a Zoltu
  deploy onto a network that already has the code broadcasts nothing.
- A manual `sol-v<version>` tag is the sole release trigger; the mechanics live
  in rainix's `rainix-tag-release` reusable.
