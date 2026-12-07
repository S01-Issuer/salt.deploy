// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {DeploySuite} from "rain-deploy-0.1.50/src/abstract/RainDeploySuitesBase.sol";
import {IConfigRegistryV5} from "rain-deploy-0.1.50/src/interface/IConfigRegistryV5.sol";
import {SupportedNetwork} from "rain-deploy-0.1.50/src/lib/LibRainDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.50/src/lib/LibRegistryAuthority.sol";
import {BeaconInitialOwnerMismatch} from "../../script/Deploy.sol";
import {LibSaltConfig} from "../../src/lib/LibSaltConfig.sol";
import {LibSaltGovernance} from "../../src/lib/LibSaltGovernance.sol";
import {LibTestDeploy} from "../lib/LibTestDeploy.sol";
import {DeployPreDeployCheckHarness} from "./DeployPreDeployCheckHarness.sol";

contract DeployBeaconInitialOwnerTest is Test {
    DeployPreDeployCheckHarness internal harness;
    /// `abi.encode`d, so `check` makes no external call before the one a revert is expected from.
    bytes[] internal sBeaconSuites;
    SupportedNetwork internal sNetwork;

    function setUp() external {
        harness = new DeployPreDeployCheckHarness();
        LibTestDeploy.etchConfigRegistry(vm);
        sBeaconSuites.push(abi.encode(harness.suite(harness.receiptVaultBeaconSuiteName())));
        sBeaconSuites.push(abi.encode(harness.suite(harness.receiptBeaconSuiteName())));
        SupportedNetwork[] memory networks = harness.deployNetworkConfigs();
        assertEq(networks.length, 1, "networks");
        sNetwork = networks[0];
    }

    function check(uint256 i) internal view {
        harness.exposedPreDeployCheck(abi.decode(sBeaconSuites[i], (DeploySuite)), sNetwork);
    }

    function bindBeaconInitialOwner(address owner) internal {
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.BEACON_INITIAL_OWNER_NAME,
            "address",
            abi.encode(owner)
        );
    }

    function testBeaconsAcceptTheGovernanceSafe() external {
        bindBeaconInitialOwner(LibSaltGovernance.GOVERNANCE_SAFE);
        for (uint256 i = 0; i < sBeaconSuites.length; i++) {
            check(i);
        }
    }

    function testBeaconsRefuseUnboundInitialOwner() external {
        for (uint256 i = 0; i < sBeaconSuites.length; i++) {
            vm.expectRevert(
                abi.encodeWithSelector(
                    IConfigRegistryV5.NameNotRegistered.selector,
                    LibRegistryAuthority.ROOT_AUTHORITY,
                    LibSaltConfig.BEACON_INITIAL_OWNER_NAME
                )
            );
            check(i);
        }
    }

    function testFuzzBeaconsRefuseAnyOtherBoundOwner(address bound) external {
        vm.assume(bound != LibSaltGovernance.GOVERNANCE_SAFE);
        bindBeaconInitialOwner(bound);
        for (uint256 i = 0; i < sBeaconSuites.length; i++) {
            vm.expectRevert(
                abi.encodeWithSelector(BeaconInitialOwnerMismatch.selector, bound, LibSaltGovernance.GOVERNANCE_SAFE)
            );
            check(i);
        }
    }

    function testBeaconsIgnoreTheAuthoriserInitialAdmin() external {
        bindBeaconInitialOwner(LibSaltGovernance.GOVERNANCE_SAFE);
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME,
            "address",
            abi.encode(address(1))
        );
        for (uint256 i = 0; i < sBeaconSuites.length; i++) {
            check(i);
        }
    }
}
