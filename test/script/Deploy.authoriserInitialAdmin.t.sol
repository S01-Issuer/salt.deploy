// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {DeploySuite} from "rain-deploy-0.1.53/src/abstract/RainDeploySuitesBase.sol";
import {IConfigRegistryV5} from "rain-deploy-0.1.53/src/interface/IConfigRegistryV5.sol";
import {SupportedNetwork} from "rain-deploy-0.1.53/src/lib/LibRainDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.53/src/lib/LibRegistryAuthority.sol";
import {
    NonCanonicalInitialAdmin
} from "rain-vats-0.2.32/src/concrete/authorize/OffchainAssetReceiptVaultAuthorizerV1.sol";
import {AuthoriserInitialAdminMismatch} from "../../script/Deploy.sol";
import {LibSaltConfig} from "../../src/lib/LibSaltConfig.sol";
import {LibSafeInvariants} from "s01-governance-0.1.1/src/lib/LibSafeInvariants.sol";
import {LibTestDeploy} from "../lib/LibTestDeploy.sol";
import {DeployPreDeployCheckHarness} from "./DeployPreDeployCheckHarness.sol";

contract DeployAuthoriserInitialAdminTest is Test {
    DeployPreDeployCheckHarness internal harness;
    /// `abi.encode`d, so `check` makes no external call before the one a revert is expected from.
    bytes internal sSuite;
    SupportedNetwork internal sNetwork;

    function setUp() external {
        harness = new DeployPreDeployCheckHarness();
        LibTestDeploy.etchConfigRegistry(vm);
        sSuite = abi.encode(harness.suite(harness.authoriserCloneSuiteName()));
        SupportedNetwork[] memory networks = harness.deployNetworkConfigs();
        assertEq(networks.length, 1, "networks");
        sNetwork = networks[0];
    }

    function check() internal view {
        harness.exposedPreDeployCheck(abi.decode(sSuite, (DeploySuite)), sNetwork);
    }

    function bindAuthoriserInitialAdminValue(bytes memory value) internal {
        LibTestDeploy.bind(
            vm, LibRegistryAuthority.ROOT_AUTHORITY, LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME, "address", value
        );
    }

    function testAuthoriserCloneAcceptsTheGovernanceSafe() external {
        bindAuthoriserInitialAdminValue(abi.encode(LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM));
        check();
    }

    function testAuthoriserCloneRefusesUnboundInitialAdmin() external {
        vm.expectRevert(
            abi.encodeWithSelector(
                IConfigRegistryV5.NameNotRegistered.selector,
                LibRegistryAuthority.ROOT_AUTHORITY,
                LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME
            )
        );
        check();
    }

    function testFuzzAuthoriserCloneRefusesAnyOtherBoundAdmin(address bound) external {
        vm.assume(bound != LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM);
        bindAuthoriserInitialAdminValue(abi.encode(bound));
        vm.expectRevert(
            abi.encodeWithSelector(
                AuthoriserInitialAdminMismatch.selector, bound, LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM
            )
        );
        check();
    }

    function testFuzzAuthoriserCloneRefusesNonCanonicalGovernanceSafe(uint96 dirty) external {
        vm.assume(dirty != 0);
        bindAuthoriserInitialAdminValue(
            abi.encode(uint256(uint160(LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM)) | (uint256(dirty) << 160))
        );
        vm.expectRevert(
            abi.encodeWithSelector(
                NonCanonicalInitialAdmin.selector,
                LibRegistryAuthority.ROOT_AUTHORITY,
                LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME
            )
        );
        check();
    }

    function testAuthoriserCloneIgnoresTheBeaconInitialOwner() external {
        bindAuthoriserInitialAdminValue(abi.encode(LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM));
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.BEACON_INITIAL_OWNER_NAME,
            "address",
            abi.encode(address(1))
        );
        check();
    }
}
