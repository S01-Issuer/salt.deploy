// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {LibRainDeploy} from "rain-deploy-0.1.62/src/lib/LibRainDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.62/src/lib/LibRegistryAuthority.sol";
import {SaltReceiptVaultBeacon} from "../../../src/concrete/SaltReceiptVaultBeacon.sol";
import {
    DEPLOYED_ADDRESS as SALT_RECEIPT_VAULT_0_1_5,
    RUNTIME_CODE as SALT_RECEIPT_VAULT_RUNTIME_CODE_0_1_5
} from "../../../src/generated/0_1_5/SaltReceiptVault.sol";
import {
    DEPLOYED_ADDRESS as SALT_RECEIPT_VAULT_BEACON_0_1_5
} from "../../../src/generated/0_1_5/SaltReceiptVaultBeacon.sol";
import {LibTestDeploy} from "../../lib/LibTestDeploy.sol";

contract SaltReceiptVaultBeaconTest is Test {
    /// The vault beacon serves the vault released at 0.1.5 and is owned by the address the root authority binds as
    /// the beacon initial owner.
    function testVaultBeaconServesTheVaultReleasedAt015OwnedByTheBoundOwner() external {
        address owner = makeAddr("owner");
        LibTestDeploy.etchConfigRegistry(vm);
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            keccak256("s01.salt.beacon-initial-owner.v1"),
            "address",
            abi.encode(owner)
        );
        vm.etch(SALT_RECEIPT_VAULT_0_1_5, SALT_RECEIPT_VAULT_RUNTIME_CODE_0_1_5);

        SaltReceiptVaultBeacon beacon = new SaltReceiptVaultBeacon();
        assertEq(beacon.implementation(), SALT_RECEIPT_VAULT_0_1_5);
        assertEq(beacon.owner(), owner);
    }

    /// The beacon this source deploys is the one released at 0.1.5, whichever vault is newest.
    function testVaultBeaconDeploysAtTheAddressReleasedAt015() external view {
        assertEq(
            LibRainDeploy.zoltuAddress(vm.getCode("src/concrete/SaltReceiptVaultBeacon.sol:SaltReceiptVaultBeacon")),
            SALT_RECEIPT_VAULT_BEACON_0_1_5
        );
    }
}
