// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {BuildMigrationsScript} from "rain-deploy-0.1.53/src/abstract/BuildMigrationsScript.sol";
import {SupportedNetwork} from "rain-deploy-0.1.53/src/lib/LibRainDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.53/src/lib/LibRegistryAuthority.sol";
import {LibSaltMigrations} from "../src/lib/LibSaltMigrations.sol";

/// @title BuildMigrations
/// @notice Writes `migrations.json` for the salt line.
contract BuildMigrations is BuildMigrationsScript {
    function writer() internal pure override returns (address) {
        return LibRegistryAuthority.ROOT_AUTHORITY;
    }

    function namespace() internal pure override returns (bytes32) {
        return LibSaltMigrations.NAMESPACE;
    }

    function lineNetworks() internal pure override returns (SupportedNetwork[] memory) {
        return LibSaltMigrations.lineNetworks();
    }
}
