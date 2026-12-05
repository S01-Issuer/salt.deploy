// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {RainDeployBroadcast} from "rain-deploy-0.1.50/src/abstract/RainDeployBroadcast.sol";
import {SaltDeploySuites} from "../src/abstract/SaltDeploySuites.sol";

contract Deploy is SaltDeploySuites, RainDeployBroadcast {}
