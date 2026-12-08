// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.53/src/lib/LibRegistryAuthority.sol";
import {BuildMigrations} from "../../script/BuildMigrations.sol";

contract BuildMigrationsWriterHarness is BuildMigrations {
    function writerAddress() external pure returns (address) {
        return writer();
    }
}

contract BuildMigrationsWriterTest is Test {
    /// The salt line's migrations are written by the root authority.
    function testWriterIsTheRootAuthority() external {
        address writer = new BuildMigrationsWriterHarness().writerAddress();
        assertEq(writer, LibRegistryAuthority.ROOT_AUTHORITY);
        assertTrue(writer != address(0));
    }
}
