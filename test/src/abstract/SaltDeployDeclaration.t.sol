// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {RainDeployVerifyDeclaration} from "rain-deploy-0.1.50/src/abstract/RainDeployVerifyDeclaration.sol";
import {SaltDeploySuites} from "src/abstract/SaltDeploySuites.sol";

contract SaltDeployDeclarationTest is SaltDeploySuites, RainDeployVerifyDeclaration {}
