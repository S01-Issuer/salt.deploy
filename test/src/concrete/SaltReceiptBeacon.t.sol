// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.62/src/lib/LibRegistryAuthority.sol";
import {SaltReceiptBeacon} from "../../../src/concrete/SaltReceiptBeacon.sol";
import {LibSaltReceiptDeploy} from "../../../src/generated/LibSaltReceiptDeploy.sol";
import {RUNTIME_CODE as SALT_RECEIPT_RUNTIME_CODE} from "../../../src/generated/candidate/SaltReceipt.sol";
import {LibTestDeploy} from "../../lib/LibTestDeploy.sol";

contract SaltReceiptBeaconTest is Test {
    /// The receipt beacon serves the SALT receipt and is owned by the address the root authority binds as the
    /// beacon initial owner.
    function testReceiptBeaconServesTheReceiptOwnedByTheBoundOwner() external {
        address owner = makeAddr("owner");
        LibTestDeploy.etchConfigRegistry(vm);
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            keccak256("s01.salt.beacon-initial-owner.v1"),
            "address",
            abi.encode(owner)
        );
        vm.etch(LibSaltReceiptDeploy.SALT_RECEIPT_DEPLOYED_ADDRESS, SALT_RECEIPT_RUNTIME_CODE);

        SaltReceiptBeacon beacon = new SaltReceiptBeacon();
        assertEq(beacon.implementation(), LibSaltReceiptDeploy.SALT_RECEIPT_DEPLOYED_ADDRESS);
        assertEq(beacon.owner(), owner);
    }
}
