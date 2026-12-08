// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {DeploySuite} from "rain-deploy-0.1.54/src/abstract/RainDeploySuitesBase.sol";
import {SupportedNetwork} from "rain-deploy-0.1.54/src/lib/LibRainDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.54/src/lib/LibRegistryAuthority.sol";
import {
    AuthoriserInitialAdminMismatch,
    BeaconInitialOwnerMismatch,
    VaultBeaconMismatch
} from "../../script/Deploy.sol";
import {LibSaltConfig} from "../../src/lib/LibSaltConfig.sol";
import {LibSaltReceiptVaultBeaconDeploy} from "../../src/lib/LibSaltReceiptVaultBeaconDeploy.sol";
import {LibSafeInvariants} from "s01-governance-0.1.2/src/lib/LibSafeInvariants.sol";
import {LibTestDeploy} from "../lib/LibTestDeploy.sol";
import {DeployPreDeployCheckHarness} from "./DeployPreDeployCheckHarness.sol";

/// Every released `suite@<tag>` key is refused on a mismatched binding exactly as its untagged key is.
contract DeployTaggedKeysTest is Test {
    DeployPreDeployCheckHarness internal harness;
    /// `abi.encode`d, so `check` makes no external call before the one a revert is expected from.
    bytes[] internal sSuites;
    SupportedNetwork internal sNetwork;

    function setUp() external {
        harness = new DeployPreDeployCheckHarness();
        LibTestDeploy.etchConfigRegistry(vm);
        SupportedNetwork[] memory networks = harness.deployNetworkConfigs();
        assertEq(networks.length, 1, "networks");
        sNetwork = networks[0];
    }

    function load(string memory name) internal {
        sSuites.push(abi.encode(harness.suite(name)));
        DeploySuite[] memory tagged = harness.taggedSuites(name);
        assertGt(tagged.length, 0, "tagged");
        for (uint256 i = 0; i < tagged.length; i++) {
            assertNotEq(keccak256(bytes(tagged[i].suite)), keccak256(bytes(name)), "untagged");
            sSuites.push(abi.encode(tagged[i]));
        }
    }

    function check(uint256 i) internal view {
        harness.exposedPreDeployCheck(abi.decode(sSuites[i], (DeploySuite)), sNetwork);
    }

    function bindAddress(bytes32 name, address value) internal {
        LibTestDeploy.bind(vm, LibRegistryAuthority.ROOT_AUTHORITY, name, "address", abi.encode(value));
    }

    function testFuzzTaggedBeaconsRefuseAnyOtherBoundOwner(address bound) external {
        vm.assume(bound != LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM);
        load(harness.receiptVaultBeaconSuiteName());
        load(harness.receiptBeaconSuiteName());
        bindAddress(LibSaltConfig.BEACON_INITIAL_OWNER_NAME, bound);
        for (uint256 i = 0; i < sSuites.length; i++) {
            vm.expectRevert(
                abi.encodeWithSelector(
                    BeaconInitialOwnerMismatch.selector, bound, LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM
                )
            );
            check(i);
        }
    }

    function testFuzzTaggedAuthoriserClonesRefuseAnyOtherBoundAdmin(address bound) external {
        vm.assume(bound != LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM);
        load(harness.authoriserCloneSuiteName());
        bindAddress(LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME, bound);
        for (uint256 i = 0; i < sSuites.length; i++) {
            vm.expectRevert(
                abi.encodeWithSelector(
                    AuthoriserInitialAdminMismatch.selector, bound, LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM
                )
            );
            check(i);
        }
    }

    function testFuzzTaggedTokensRefuseAnyOtherBoundVaultBeacon(address bound) external {
        address expected = LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS;
        vm.assume(bound != expected);
        load(harness.tokenSuiteName());
        bindAddress(LibSaltConfig.VAULT_BEACON_NAME, bound);
        for (uint256 i = 0; i < sSuites.length; i++) {
            vm.expectRevert(abi.encodeWithSelector(VaultBeaconMismatch.selector, bound, expected));
            check(i);
        }
    }
}
