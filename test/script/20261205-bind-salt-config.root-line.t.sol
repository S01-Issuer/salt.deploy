// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {MIGRATION_HEAD_GENESIS} from "rain-deploy-0.1.56/src/interface/IMigrationRegistryV5.sol";
import {IRecordScriptHooks} from "rain-deploy-0.1.56/src/abstract/RootLineRecordScriptTest.sol";

import {LibSaltMigrations} from "../../src/lib/LibSaltMigrations.sol";
import {BindSaltConfigHarness} from "./BindSaltConfigHarness.sol";
import {LibTestSaltBind} from "../lib/LibTestSaltBind.sol";
import {SaltRootLineRecordScriptTest} from "../abstract/SaltRootLineRecordScriptTest.sol";

/// @title BindSaltConfigRootLineTest
/// @notice The bind on Ethereum at the pinned block, opening the salt line onto genesis.
contract BindSaltConfigRootLineTest is SaltRootLineRecordScriptTest {
    function newScript() internal override returns (IRecordScriptHooks) {
        return IRecordScriptHooks(address(new BindSaltConfigHarness("root-line")));
    }

    function declaredId() internal pure override returns (bytes32) {
        return LibSaltMigrations.BIND_SALT_CONFIG;
    }

    function declaredOnto() internal pure override returns (bytes32) {
        return MIGRATION_HEAD_GENESIS;
    }

    function landBeforeOnto() internal override {
        LibTestSaltBind.select(vm);
    }

    function landOnto() internal override {}
}
