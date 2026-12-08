// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {RainDeployVerifyDeclaration} from "rain-deploy-0.1.56/src/abstract/RainDeployVerifyDeclaration.sol";
import {DeployDeclaration, RainDeploySuitesBase} from "rain-deploy-0.1.56/src/abstract/RainDeploySuitesBase.sol";

import {SaltDeploySuites} from "../../../src/abstract/SaltDeploySuites.sol";

/// @title SaltDeployDeclarationTest
/// @notice The suite fields only a dispatch, a verifier or a broadcast reads.
contract SaltDeployDeclarationTest is SaltDeploySuites, RainDeployVerifyDeclaration {
    function declaration()
        internal
        view
        override(SaltDeploySuites, RainDeploySuitesBase)
        returns (DeployDeclaration memory)
    {
        return super.declaration();
    }
}
