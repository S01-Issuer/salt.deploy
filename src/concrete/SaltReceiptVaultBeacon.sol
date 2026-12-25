// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {UpgradeableBeacon} from "@openzeppelin-contracts-5.7.0/proxy/beacon/UpgradeableBeacon.sol";
import {LibSaltReceiptVaultDeploy} from "../generated/LibSaltReceiptVaultDeploy.sol";
import {LibSaltConfig} from "../lib/LibSaltConfig.sol";

/// @notice The owner must never call `renounceOwnership`.
contract SaltReceiptVaultBeacon is
    UpgradeableBeacon(LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS, LibSaltConfig.beaconInitialOwner())
{}
