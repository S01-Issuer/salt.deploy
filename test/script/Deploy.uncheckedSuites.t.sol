// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {DeploySuite} from "rain-deploy-0.1.54/src/abstract/RainDeploySuitesBase.sol";
import {SupportedNetwork} from "rain-deploy-0.1.54/src/lib/LibRainDeploy.sol";
import {LibTestDeploy} from "../lib/LibTestDeploy.sol";
import {DeployPreDeployCheckHarness} from "./DeployPreDeployCheckHarness.sol";

contract DeployUncheckedSuitesTest is Test {
    function testSuitesResolvingNoBindingPassWithNothingBound() external {
        DeployPreDeployCheckHarness harness = new DeployPreDeployCheckHarness();
        LibTestDeploy.etchConfigRegistry(vm);
        SupportedNetwork[] memory networks = harness.deployNetworkConfigs();
        assertEq(networks.length, 1, "networks");
        string[] memory names = harness.uncheckedSuiteNames();
        for (uint256 i = 0; i < names.length; i++) {
            DeploySuite[] memory tagged = harness.taggedSuites(names[i]);
            assertGt(tagged.length, 0, "tagged");
            for (uint256 j = 0; j < tagged.length; j++) {
                assertNotEq(keccak256(bytes(tagged[j].suite)), keccak256(bytes(names[i])), "untagged");
                harness.exposedPreDeployCheck(tagged[j], networks[0]);
            }
        }
    }
}
