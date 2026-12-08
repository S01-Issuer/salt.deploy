// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {DeployCandidate} from "rain-deploy-0.1.53/src/abstract/RainDeploySuitesBase.sol";
import {CloneDeploy} from "rain-factory-0.2.30/src/lib/LibRainDeployClone.sol";
import {SaltDeploySuites} from "../../../src/abstract/SaltDeploySuites.sol";

contract SaltDeploySuitesCandidatesTest is SaltDeploySuites, Test {
    /// Every Zoltu candidate compiles from source, so none carries an unanchorable reason.
    function testZoltuCandidatesAreAnchored() external pure {
        DeployCandidate[] memory candidates = zoltuCandidates();
        for (uint256 i = 0; i < candidates.length; i++) {
            assertEq(candidates[i].unanchorableReason, "");
        }
    }

    /// The receipt's runtime calls nothing at a fixed address, so it has no dependencies.
    function testReceiptHasNoDependencies() external pure {
        assertEq(receiptCandidate().snapshot.dependencies.length, 0);
    }

    /// The authoriser clone deploys at the `s01.salt.authoriser.v1` salt.
    function testAuthoriserCloneSalt() external pure {
        CloneDeploy[] memory clones = authoriserClones();
        assertEq(clones.length, 1);
        assertEq(clones[0].salt, keccak256("s01.salt.authoriser.v1"));
    }
}
