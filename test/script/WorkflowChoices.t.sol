// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {WorkflowChoicesTest} from "rain-deploy-0.1.54/src/abstract/WorkflowChoicesTest.sol";
import {SupportedNetwork} from "rain-deploy-0.1.54/src/lib/LibRainDeploy.sol";

import {LibSaltMigrations} from "../../src/lib/LibSaltMigrations.sol";

/// @title SaltWorkflowChoicesTest
/// @notice The `run-script` dispatch choices name existing scripts and the networks with a salt line.
contract SaltWorkflowChoicesTest is WorkflowChoicesTest {
    function lineNetworks() internal pure override returns (SupportedNetwork[] memory) {
        return LibSaltMigrations.lineNetworks();
    }
}
