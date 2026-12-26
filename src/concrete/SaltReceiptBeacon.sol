// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {UpgradeableBeacon} from "@openzeppelin-contracts-5.7.0/proxy/beacon/UpgradeableBeacon.sol";
import {LibSaltReceiptDeploy} from "../generated/LibSaltReceiptDeploy.sol";
import {LibSaltConfig} from "../lib/LibSaltConfig.sol";

/// @notice The owner must never call `renounceOwnership`.
contract SaltReceiptBeacon is
    UpgradeableBeacon(LibSaltReceiptDeploy.SALT_RECEIPT_DEPLOYED_ADDRESS, LibSaltConfig.beaconInitialOwner())
{}
