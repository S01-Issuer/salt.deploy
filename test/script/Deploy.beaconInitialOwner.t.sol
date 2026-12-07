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

    function setUp() external {
        harness = new DeployPreDeployCheckHarness();
        LibTestDeploy.etchConfigRegistry(vm);
    }

    function beaconSuites() internal view returns (DeploySuite[] memory) {
        DeploySuite[] memory suites = new DeploySuite[](2);
        suites[0] = harness.suite(harness.receiptVaultBeaconSuiteName());
        suites[1] = harness.suite(harness.receiptBeaconSuiteName());
        return suites;
    }

    function network() internal view returns (SupportedNetwork memory) {
        SupportedNetwork[] memory networks = harness.deployNetworkConfigs();
        assertEq(networks.length, 1, "networks");
        return networks[0];
    }

    function bindBeaconInitialOwner(address owner) internal {
        LibTestDeploy.bind(
            vm, LibRegistryAuthority.ROOT_AUTHORITY, LibSaltConfig.BEACON_INITIAL_OWNER_NAME, "address", abi.encode(owner)
        );
    }

    function testBeaconsAcceptTheGovernanceSafe() external {
        bindBeaconInitialOwner(LibSaltGovernance.GOVERNANCE_SAFE);
        DeploySuite[] memory suites = beaconSuites();
        for (uint256 i = 0; i < suites.length; i++) {
            harness.exposedPreDeployCheck(suites[i], network());
        }
    }

    function testBeaconsRefuseUnboundInitialOwner() external {
        DeploySuite[] memory suites = beaconSuites();
        for (uint256 i = 0; i < suites.length; i++) {
            vm.expectRevert(
                abi.encodeWithSelector(
                    IConfigRegistryV5.NameNotRegistered.selector,
                    LibRegistryAuthority.ROOT_AUTHORITY,
                    LibSaltConfig.BEACON_INITIAL_OWNER_NAME
                )
            );
            harness.exposedPreDeployCheck(suites[i], network());
        }
    }

    function testFuzzBeaconsRefuseAnyOtherBoundOwner(address bound) external {
        vm.assume(bound != LibSaltGovernance.GOVERNANCE_SAFE);
        bindBeaconInitialOwner(bound);
        DeploySuite[] memory suites = beaconSuites();
        for (uint256 i = 0; i < suites.length; i++) {
            vm.expectRevert(
                abi.encodeWithSelector(BeaconInitialOwnerMismatch.selector, bound, LibSaltGovernance.GOVERNANCE_SAFE)
            );
            harness.exposedPreDeployCheck(suites[i], network());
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
        DeploySuite[] memory suites = beaconSuites();
        for (uint256 i = 0; i < suites.length; i++) {
            harness.exposedPreDeployCheck(suites[i], network());
        }
    }
}
