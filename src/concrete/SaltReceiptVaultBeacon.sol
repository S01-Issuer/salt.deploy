// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {UpgradeableBeacon} from "@openzeppelin-contracts-5.7.0/proxy/beacon/UpgradeableBeacon.sol";
import {DEPLOYED_ADDRESS as SALT_RECEIPT_VAULT_0_1_5} from "../generated/0_1_5/SaltReceiptVault.sol";
import {LibSaltConfig} from "../lib/LibSaltConfig.sol";

/// @notice The owner must never call `renounceOwnership`.
/// @dev Its address follows its first implementation, so that is one frozen release; later vaults arrive by upgrade.
contract SaltReceiptVaultBeacon is UpgradeableBeacon(SALT_RECEIPT_VAULT_0_1_5, LibSaltConfig.beaconInitialOwner()) {}
