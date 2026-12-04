// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2026 S01 Issuer GmbH
pragma solidity =0.8.25;

import {RainDeployVerifySnapshot} from "rain-deploy-0.1.47/src/abstract/RainDeployVerifySnapshot.sol";
import {SaltDeploySuites} from "src/abstract/SaltDeploySuites.sol";

contract SaltDeploySnapshotTest is SaltDeploySuites, RainDeployVerifySnapshot {}
