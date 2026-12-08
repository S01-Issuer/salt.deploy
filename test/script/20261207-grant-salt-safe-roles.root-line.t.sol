// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {MIGRATION_HEAD_GENESIS} from "rain-deploy-0.1.53/src/interface/IMigrationRegistryV5.sol";
import {LibRainDeploy} from "rain-deploy-0.1.53/src/lib/LibRainDeploy.sol";
import {IRecordScriptHooks} from "rain-deploy-0.1.53/src/abstract/RootLineRecordScriptTest.sol";
import {
    RootLineRecordOntoRecordScriptTest
} from "rain-deploy-0.1.53/src/abstract/RootLineRecordOntoRecordScriptTest.sol";
import {ICloneableFactoryV6} from "rain-factory-0.2.30/src/interface/deprecated/ICloneableFactoryV6.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_ADDRESS
} from "rain-factory-deploy-0.2.19/src/generated/candidate/CloneFactory.sol";

import {DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS} from "../../src/generated/candidate/SaltAuthorizerClone.sol";
import {
    CREATION_CODE as SALT_AUTHORIZER_CREATION_CODE
} from "../../src/generated/candidate/SaltOffchainAssetReceiptVaultAuthorizerV1.sol";
import {LibSaltAuthoriserClone, SALT_AUTHORISER_CLONE_SALT} from "../../src/lib/LibSaltAuthoriserClone.sol";
import {LibSaltMigrations} from "../../src/lib/LibSaltMigrations.sol";
import {GrantSaltSafeRolesHarness} from "./GrantSaltSafeRolesHarness.sol";
import {LibTestSaltBind} from "../lib/LibTestSaltBind.sol";
import {SaltRootLineRecordScriptTest} from "../abstract/SaltRootLineRecordScriptTest.sol";

/// @title GrantSaltSafeRolesRootLineTest
/// @notice The grant on Ethereum at the pinned block with every salt name bound under the root and the authoriser
/// clone deployed, onto the salt config bind record.
contract GrantSaltSafeRolesRootLineTest is SaltRootLineRecordScriptTest, RootLineRecordOntoRecordScriptTest {
    function newScript() internal override returns (IRecordScriptHooks) {
        return IRecordScriptHooks(address(new GrantSaltSafeRolesHarness("root-line")));
    }

    function declaredId() internal pure override returns (bytes32) {
        return LibSaltMigrations.GRANT_SALT_SAFE_ROLES;
    }

    function declaredOnto() internal pure override returns (bytes32) {
        return LibSaltMigrations.BIND_SALT_CONFIG;
    }

    function landBeforeOnto() internal override {
        LibTestSaltBind.select(vm);
        (bytes32[] memory names, string[] memory types, bytes[] memory values) = LibTestSaltBind.expected();
        for (uint256 i = 0; i < names.length; i++) {
            LibTestSaltBind.bind(vm, names[i], types[i], values[i]);
        }
        LibRainDeploy.deployZoltu(SALT_AUTHORIZER_CREATION_CODE);
        address clone = ICloneableFactoryV6(CLONE_FACTORY_ADDRESS)
            .cloneDeterministicOpenSalt(
                LibSaltAuthoriserClone.implementation(), LibSaltAuthoriserClone.cloneData(), SALT_AUTHORISER_CLONE_SALT
            );
        assertEq(clone, SALT_AUTHORIZER_CLONE_ADDRESS, "clone address");
    }

    function landOnto() internal override {
        record(safeAddress(), LibSaltMigrations.BIND_SALT_CONFIG, MIGRATION_HEAD_GENESIS);
        vm.warp(block.timestamp + 1);
    }
}
