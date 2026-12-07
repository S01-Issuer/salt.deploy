// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {BuildMigrationsDeclaredTest} from "rain-deploy-0.1.51/src/abstract/BuildMigrationsDeclaredTest.sol";
import {SupportedNetwork} from "rain-deploy-0.1.51/src/lib/LibRainDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.51/src/lib/LibRegistryAuthority.sol";

import {LibSaltMigrations} from "../../src/lib/LibSaltMigrations.sol";

/// @title SaltBuildMigrationsDeclaredTest
/// @notice Every migration the salt scripts declare, read from `migrations.json`.
contract SaltBuildMigrationsDeclaredTest is BuildMigrationsDeclaredTest {
    function writer() internal pure override returns (address) {
        return LibRegistryAuthority.ROOT_AUTHORITY;
    }

    function namespace() internal pure override returns (bytes32) {
        return LibSaltMigrations.NAMESPACE;
    }

    function lineNetworks() internal pure override returns (SupportedNetwork[] memory) {
        return LibSaltMigrations.lineNetworks();
    }

    function testEveryChainBindsTheConfigThenGrantsTheRoles() external view {
        (string memory json, uint256 rows) = manifest();
        SupportedNetwork[] memory nets = lineNetworks();
        for (uint256 n = 0; n < nets.length; n++) {
            uint256[] memory order = line(json, rows, nets[n].chainId);
            assertEq(idOf(json, order[0]), LibSaltMigrations.BIND_SALT_CONFIG, "first");
            assertEq(idOf(json, order[1]), LibSaltMigrations.GRANT_SALT_SAFE_ROLES, "second");
        }
    }
}
