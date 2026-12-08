// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {RainDeployVerifyChain} from "rain-deploy-0.1.54/src/abstract/RainDeployVerifyChain.sol";
import {SaltDeploySuites} from "src/abstract/SaltDeploySuites.sol";

contract SaltDeployChainTest is SaltDeploySuites, RainDeployVerifyChain {}
