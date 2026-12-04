# CLAUDE.md

Only what an agent would get wrong from this repo alone.

## What this repo is

Deploy pins for the SALT vault set: `SaltReceiptVault`, `SaltReceipt`, their two beacons and the authorizer
(all Zoltu), the authorizer clone (CloneFactory) and the one SALT token (registry beacon proxy). The vault,
receipt and authorizer logic is NOT here; it arrives as the `rain-vats` Soldeer dependency.

## Compiler settings move every address

- `optimizer_runs = 183`: the vats vault exceeds EIP-170 at higher runs. Do not copy 100,000 from sibling deploy
  repos.
- `cbor_metadata = false`, `bytecode_hash = "none"`, solc `0.8.25`, `evm_version = "cancun"`. Zoltu addresses are a
  pure function of the bytecode, so any change here moves every pin.
- Pragma: concrete contracts, scripts and tests pin `=0.8.25`; libraries and generated files float `^0.8.25`.

## Chain-invariant bytecode

- The beacons' initial owner and the authorizer clone's initial admin are resolved from `ROOT_AUTHORITY`
  ConfigRegistry bindings (`LibSaltConfig`), so the deployed code is identical on every network. Never put the
  salt Safe address, a chain id or any per-chain value into deployed bytecode or clone/proxy init data.
- One CloneFactory: the `rain-factory-deploy` candidate, the same one `rain-vats` pins via `LibCloneFactoryDeploy`.
  Both the authorizer clone and the token use it; do not reintroduce an older factory.

## Generated files

- `src/generated/`, `src/lib/LibSalt*Deploy.sol`, `src/lib/Lib*Released.sol`, `src/lib/LibReleasedSuites.sol` and
  `src/generated/SaltTokenProxy.sol` are written by `script/Build.sol`. Do not hand-edit; rerun the build.
- `src/generated/candidate/` is the rolling snapshot. `src/generated/<tag>/` is frozen and append-only: a release
  adds one, never edits or deletes one.
- `[external.package].version` is the last released version; only a release moves it.

## Headers

Every file: `// SPDX-License-Identifier: LicenseRef-DCL-1.0` and
`// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd`. No other copyright holder.
