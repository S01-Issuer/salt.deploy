// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {Safe} from "safe-global-safe-smart-account-1.4.1-3/contracts/Safe.sol";
import {IAccessControl} from "@openzeppelin-contracts-5.7.0/access/IAccessControl.sol";
import {MIGRATION_HEAD_GENESIS} from "rain-deploy-0.1.53/src/interface/IMigrationRegistryV5.sol";
import {LibMigrationRegistryDeploy} from "rain-deploy-0.1.53/src/lib/LibMigrationRegistryDeploy.sol";
import {LibRainDeploy} from "rain-deploy-0.1.53/src/lib/LibRainDeploy.sol";
import {SafeTx} from "rain-deploy-0.1.53/src/lib/LibSafeTx.sol";
import {LibSafeFork} from "rain-deploy-0.1.53/src/lib/LibSafeFork.sol";
import {LibSafeTxBuilderJson} from "rain-deploy-0.1.53/src/lib/LibSafeTxBuilderJson.sol";
import {ICloneableFactoryV6} from "rain-factory-0.2.30/src/interface/deprecated/ICloneableFactoryV6.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_ADDRESS
} from "rain-factory-deploy-0.2.19/src/generated/candidate/CloneFactory.sol";
import {CERTIFY, DEPOSIT, WITHDRAW} from "rain-vats-0.2.32/src/abstract/OffchainAssetReceiptVault.sol";
import {
    CERTIFY_ADMIN,
    CONFISCATE_RECEIPT_ADMIN,
    CONFISCATE_SHARES_ADMIN,
    DEPOSIT_ADMIN,
    WITHDRAW_ADMIN
} from "rain-vats-0.2.32/src/concrete/authorize/OffchainAssetReceiptVaultAuthorizerV1.sol";

import {
    SaltSafeRoleMissing,
    UnexpectedAuthorizerCloneCodeHash
} from "../../script/20261207-grant-salt-safe-roles.s.sol";
import {
    BYTECODE_HASH as SALT_AUTHORIZER_CLONE_CODEHASH,
    DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS
} from "../../src/generated/candidate/SaltAuthorizerClone.sol";
import {
    CREATION_CODE as SALT_AUTHORIZER_CREATION_CODE
} from "../../src/generated/candidate/SaltOffchainAssetReceiptVaultAuthorizerV1.sol";
import {LibSaltAuthoriserClone, SALT_AUTHORISER_CLONE_SALT} from "../../src/lib/LibSaltAuthoriserClone.sol";
import {LibSaltConfig} from "../../src/lib/LibSaltConfig.sol";
import {LibSaltGovernance} from "../../src/lib/LibSaltGovernance.sol";
import {LibSafeInvariants} from "s01-governance-0.1.1/src/lib/LibSafeInvariants.sol";
import {LibSaltMigrations, UnexpectedMigrationLine} from "../../src/lib/LibSaltMigrations.sol";
import {BindSaltConfigHarness} from "./BindSaltConfigHarness.sol";
import {GrantSaltSafeRolesHarness} from "./GrantSaltSafeRolesHarness.sol";
import {LibTestSaltBind} from "../lib/LibTestSaltBind.sol";

contract GrantSaltSafeRolesTest is Test {
    address internal constant SAFE = LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM;
    address internal constant SALT_SAFE = LibSaltGovernance.SALT_SAFE;
    IAccessControl internal constant AUTHORIZER = IAccessControl(SALT_AUTHORIZER_CLONE_ADDRESS);

    function roles() internal pure returns (bytes32[] memory) {
        bytes32[] memory r = new bytes32[](3);
        r[0] = DEPOSIT;
        r[1] = WITHDRAW;
        r[2] = CERTIFY;
        return r;
    }

    function adminRoles() internal pure returns (bytes32[] memory) {
        bytes32[] memory r = new bytes32[](5);
        r[0] = CERTIFY_ADMIN;
        r[1] = CONFISCATE_RECEIPT_ADMIN;
        r[2] = CONFISCATE_SHARES_ADMIN;
        r[3] = DEPOSIT_ADMIN;
        r[4] = WITHDRAW_ADMIN;
        return r;
    }

    function deployClone() internal {
        LibRainDeploy.deployZoltu(SALT_AUTHORIZER_CREATION_CODE);
        address clone = ICloneableFactoryV6(CLONE_FACTORY_ADDRESS)
            .cloneDeterministicOpenSalt(
                LibSaltAuthoriserClone.implementation(), LibSaltAuthoriserClone.cloneData(), SALT_AUTHORISER_CLONE_SALT
            );
        assertEq(clone, SALT_AUTHORIZER_CLONE_ADDRESS, "clone address");
    }

    function executeBind() internal {
        BindSaltConfigHarness bind = new BindSaltConfigHarness("grant-roles");
        LibSafeFork.executeBundle(vm, Safe(payable(SAFE)), bind.callAuthorBundle());
        vm.warp(block.timestamp + 1);
    }

    /// Ethereum with the bind bundle executed and the authoriser clone deployed.
    function fork(string memory tag) internal returns (GrantSaltSafeRolesHarness) {
        LibTestSaltBind.select(vm);
        executeBind();
        deployClone();
        return new GrantSaltSafeRolesHarness(tag);
    }

    function grantDirect(bytes32 role) internal {
        vm.prank(SAFE);
        AUTHORIZER.grantRole(role, SALT_SAFE);
    }

    function assertSaltSafeHoldsEveryRole() internal view {
        bytes32[] memory r = roles();
        for (uint256 i = 0; i < r.length; i++) {
            assertTrue(AUTHORIZER.hasRole(r[i], SALT_SAFE), "salt Safe role");
        }
    }

    function assertRecordedNow() internal view {
        assertEq(LibSaltMigrations.applied(LibSaltMigrations.GRANT_SALT_SAFE_ROLES), block.timestamp, "record moment");
        assertEq(LibSaltMigrations.head(), LibSaltMigrations.GRANT_SALT_SAFE_ROLES, "line head");
    }

    function testClonesAdminRolesAreTheGovernanceSafesNotTheSaltSafes() external {
        fork("admins");
        bytes32[] memory admins = adminRoles();
        for (uint256 i = 0; i < admins.length; i++) {
            assertTrue(AUTHORIZER.hasRole(admins[i], SAFE), "governance Safe admin");
            assertFalse(AUTHORIZER.hasRole(admins[i], SALT_SAFE), "salt Safe not admin");
        }
        bytes32[] memory r = roles();
        for (uint256 i = 0; i < r.length; i++) {
            assertFalse(AUTHORIZER.hasRole(r[i], SALT_SAFE), "salt Safe starts without role");
        }
    }

    function testBundleGrantsEveryRoleThenRecordsOntoBind() external {
        GrantSaltSafeRolesHarness script = fork("full");
        assertEq(LibSaltMigrations.head(), LibSaltMigrations.BIND_SALT_CONFIG, "starts at bind");

        uint256 preRun = vm.snapshotState();
        script.run();
        vm.revertToState(preRun);

        string memory artifactPath = script.callArtifactPath();
        script.verify(artifactPath);
        (, address artifactSafe, SafeTx[] memory txs) = LibSafeTxBuilderJson.fromJson(vm, vm.readFile(artifactPath));
        assertEq(artifactSafe, SAFE, "artifact Safe");
        assertEq(txs.length, 4, "three grants and the record");
        bytes32[] memory r = roles();
        for (uint256 i = 0; i < r.length; i++) {
            assertEq(txs[i].to, SALT_AUTHORIZER_CLONE_ADDRESS, "grant target");
            assertEq(txs[i].value, 0, "grant value");
            assertEq(txs[i].data, abi.encodeCall(IAccessControl.grantRole, (r[i], SALT_SAFE)), "grant data");
        }
        assertEq(txs[3].to, LibMigrationRegistryDeploy.MIGRATION_REGISTRY_DEPLOYED_ADDRESS, "record target");

        LibSafeFork.executeBundle(vm, Safe(payable(SAFE)), txs);
        assertSaltSafeHoldsEveryRole();
        assertRecordedNow();
        script.callAssertPostState();

        vm.expectRevert(
            abi.encodeWithSelector(UnexpectedMigrationLine.selector, LibSaltMigrations.GRANT_SALT_SAFE_ROLES)
        );
        script.callPreflight();
        vm.expectRevert(
            abi.encodeWithSelector(UnexpectedMigrationLine.selector, LibSaltMigrations.GRANT_SALT_SAFE_ROLES)
        );
        script.run();
    }

    function testRolesAlreadyHeldAreSkippedAndStillRecorded() external {
        GrantSaltSafeRolesHarness script = fork("skip");
        bytes32[] memory r = roles();
        for (uint256 held = 0; held < 2 ** r.length; held++) {
            uint256 before = vm.snapshotState();
            uint256 missing = 0;
            for (uint256 i = 0; i < r.length; i++) {
                if ((held >> i) & 1 == 1) grantDirect(r[i]);
                else missing++;
            }
            vm.warp(block.timestamp + 1);

            script.callPreflight();
            SafeTx[] memory txs = script.callAuthorBundle();
            assertEq(txs.length, missing + 1, "missing grants and the record");
            uint256 j = 0;
            for (uint256 i = 0; i < r.length; i++) {
                if ((held >> i) & 1 == 0) {
                    assertEq(txs[j++].data, abi.encodeCall(IAccessControl.grantRole, (r[i], SALT_SAFE)), "grant data");
                }
            }
            assertEq(txs[missing].to, LibMigrationRegistryDeploy.MIGRATION_REGISTRY_DEPLOYED_ADDRESS, "record target");

            LibSafeFork.executeBundle(vm, Safe(payable(SAFE)), txs);
            assertSaltSafeHoldsEveryRole();
            assertRecordedNow();
            script.callAssertPostState();
            vm.revertToState(before);
        }
    }

    function testAbsentCloneIsRefused() external {
        LibTestSaltBind.select(vm);
        executeBind();
        GrantSaltSafeRolesHarness script = new GrantSaltSafeRolesHarness("clone-absent");
        vm.expectRevert(
            abi.encodeWithSelector(
                UnexpectedAuthorizerCloneCodeHash.selector,
                SALT_AUTHORIZER_CLONE_CODEHASH,
                SALT_AUTHORIZER_CLONE_ADDRESS.codehash
            )
        );
        script.callPreflight();
    }

    function testCloneWithOtherCodeIsRefused() external {
        GrantSaltSafeRolesHarness script = fork("clone-other");
        vm.etch(SALT_AUTHORIZER_CLONE_ADDRESS, hex"00");
        vm.expectRevert(
            abi.encodeWithSelector(
                UnexpectedAuthorizerCloneCodeHash.selector, SALT_AUTHORIZER_CLONE_CODEHASH, keccak256(hex"00")
            )
        );
        script.callPreflight();
    }

    function testSaltLineNotAtBindIsRefused() external {
        LibTestSaltBind.select(vm);
        (bytes32[] memory names, string[] memory types, bytes[] memory values) = LibTestSaltBind.expected();
        for (uint256 i = 0; i < names.length; i++) {
            if (names[i] == LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME) {
                LibTestSaltBind.bind(vm, names[i], types[i], values[i]);
            }
        }
        deployClone();
        GrantSaltSafeRolesHarness script = new GrantSaltSafeRolesHarness("line-genesis");
        vm.expectRevert(abi.encodeWithSelector(UnexpectedMigrationLine.selector, MIGRATION_HEAD_GENESIS));
        script.callPreflight();

        bytes32 other = keccak256("another salt migration");
        LibTestSaltBind.record(vm, SAFE, other, MIGRATION_HEAD_GENESIS);
        vm.expectRevert(abi.encodeWithSelector(UnexpectedMigrationLine.selector, other));
        script.callPreflight();
    }

    function testMissingRoleFailsThePostCheck() external {
        GrantSaltSafeRolesHarness script = fork("post-missing");
        LibSafeFork.executeBundle(vm, Safe(payable(SAFE)), script.callAuthorBundle());
        script.callAssertPostState();
        bytes32[] memory r = roles();
        for (uint256 i = 0; i < r.length; i++) {
            uint256 before = vm.snapshotState();
            vm.prank(SAFE);
            AUTHORIZER.revokeRole(r[i], SALT_SAFE);
            vm.expectRevert(abi.encodeWithSelector(SaltSafeRoleMissing.selector, r[i]));
            script.callAssertPostState();
            vm.revertToState(before);
        }
    }

    function testArtifactIsTheChainsJsonUnderOut() external {
        GrantSaltSafeRolesHarness script = new GrantSaltSafeRolesHarness("path");
        vm.chainId(1);
        assertEq(script.callScriptArtifactPath(), "out/20261207-grant-salt-safe-roles-1.json");
    }
}
