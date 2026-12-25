// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {Safe} from "safe-global-safe-smart-account-1.4.1-3/contracts/Safe.sol";
import {MIGRATION_HEAD_GENESIS} from "rain-deploy-0.1.62/src/interface/IMigrationRegistryV5.sol";
import {LibConfigRegistryDeploy} from "rain-deploy-0.1.62/src/generated/LibConfigRegistryDeploy.sol";
import {LibMigrationRegistryDeploy} from "rain-deploy-0.1.62/src/generated/LibMigrationRegistryDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.62/src/lib/LibRegistryAuthority.sol";
import {SafeTx} from "rain-deploy-0.1.62/src/lib/LibSafeTx.sol";
import {LibSafeFork} from "rain-deploy-0.1.62/src/lib/LibSafeFork.sol";
import {LibSafeTxBuilderJson} from "rain-deploy-0.1.62/src/lib/LibSafeTxBuilderJson.sol";

import {SafeNotRootConfigDelegate} from "../../script/20261205-bind-salt-config.s.sol";
import {RootNameBoundToOther} from "rain-deploy-0.1.62/src/lib/LibRootConfigBinding.sol";
import {LibSafeInvariants} from "s01-governance-0.1.3/src/lib/LibSafeInvariants.sol";
import {
    LibSaltMigrations,
    SaltLineWriterNotApproved,
    UnexpectedMigrationLine
} from "../../src/lib/LibSaltMigrations.sol";
import {BindSaltConfigHarness} from "./BindSaltConfigHarness.sol";
import {LibTestSaltBind} from "../lib/LibTestSaltBind.sol";

contract BindSaltConfigTest is Test {
    address internal constant SAFE = LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM;

    function fork(string memory tag) internal returns (BindSaltConfigHarness) {
        LibTestSaltBind.select(vm);
        return new BindSaltConfigHarness(tag);
    }

    function assertAllBoundAt(uint256 moment) internal view {
        (bytes32[] memory names, string[] memory types, bytes[] memory values) = LibTestSaltBind.expected();
        for (uint256 i = 0; i < names.length; i++) {
            (bytes memory value, uint256 registeredAt, bytes32 typeHash) =
                LibTestSaltBind.CONFIG_REGISTRY.getV5(LibRegistryAuthority.ROOT_AUTHORITY, names[i]);
            assertEq(value, values[i], "value");
            assertEq(typeHash, keccak256(bytes(types[i])), "type");
            assertEq(registeredAt, moment, "moment");
        }
    }

    function assertRecordedNow() internal view {
        assertEq(LibSaltMigrations.applied(LibSaltMigrations.BIND_SALT_CONFIG), block.timestamp, "record moment");
        assertEq(LibSaltMigrations.head(), LibSaltMigrations.BIND_SALT_CONFIG, "line head");
    }

    function testBundleBindsEveryNameAndRecordsOntoGenesis() external {
        BindSaltConfigHarness script = fork("full");
        assertEq(LibSaltMigrations.head(), MIGRATION_HEAD_GENESIS, "starts at genesis");

        uint256 preRun = vm.snapshotState();
        script.run();
        vm.revertToState(preRun);

        string memory artifactPath = script.callArtifactPath();
        script.verify(artifactPath);
        (, address artifactSafe, SafeTx[] memory txs) = LibSafeTxBuilderJson.fromJson(vm, vm.readFile(artifactPath));
        assertEq(artifactSafe, SAFE, "artifact Safe");
        assertEq(txs.length, 6, "five binds and the record");
        for (uint256 i = 0; i < 5; i++) {
            assertEq(txs[i].to, LibConfigRegistryDeploy.CONFIG_REGISTRY_DEPLOYED_ADDRESS, "bind target");
        }
        assertEq(txs[5].to, LibMigrationRegistryDeploy.MIGRATION_REGISTRY_DEPLOYED_ADDRESS, "record target");

        LibSafeFork.executeBundle(vm, Safe(payable(SAFE)), txs);
        assertAllBoundAt(block.timestamp);
        assertRecordedNow();
        script.callAssertPostState();

        vm.expectRevert(abi.encodeWithSelector(UnexpectedMigrationLine.selector, LibSaltMigrations.BIND_SALT_CONFIG));
        script.callPreflight();
        vm.expectRevert(abi.encodeWithSelector(UnexpectedMigrationLine.selector, LibSaltMigrations.BIND_SALT_CONFIG));
        script.run();
    }

    function testNameAlreadyBoundToItsValueIsSkippedAndStillRecorded() external {
        BindSaltConfigHarness script = fork("skip");
        (bytes32[] memory names, string[] memory types, bytes[] memory values) = LibTestSaltBind.expected();
        for (uint256 i = 0; i < names.length; i++) {
            uint256 before = vm.snapshotState();
            LibTestSaltBind.bind(vm, names[i], types[i], values[i]);
            uint256 boundAt = block.timestamp;
            vm.warp(block.timestamp + 1);

            script.callPreflight();
            SafeTx[] memory txs = script.callAuthorBundle();
            assertEq(txs.length, 5, "four binds and the record");
            LibSafeFork.executeBundle(vm, Safe(payable(SAFE)), txs);

            (, uint256 registeredAt,) =
                LibTestSaltBind.CONFIG_REGISTRY.getV5(LibRegistryAuthority.ROOT_AUTHORITY, names[i]);
            assertEq(registeredAt, boundAt, "skipped name not rebound");
            assertRecordedNow();
            script.callAssertPostState();
            vm.revertToState(before);
        }
    }

    function testEveryNameAlreadyBoundLeavesOnlyTheRecord() external {
        BindSaltConfigHarness script = fork("all-bound");
        (bytes32[] memory names, string[] memory types, bytes[] memory values) = LibTestSaltBind.expected();
        for (uint256 i = 0; i < names.length; i++) {
            LibTestSaltBind.bind(vm, names[i], types[i], values[i]);
        }
        uint256 boundAt = block.timestamp;
        vm.warp(block.timestamp + 1);

        SafeTx[] memory txs = script.callAuthorBundle();
        assertEq(txs.length, 1, "the record alone");
        assertEq(txs[0].to, LibMigrationRegistryDeploy.MIGRATION_REGISTRY_DEPLOYED_ADDRESS, "record target");
        LibSafeFork.executeBundle(vm, Safe(payable(SAFE)), txs);
        assertAllBoundAt(boundAt);
        assertRecordedNow();
        script.callAssertPostState();
    }

    function testNameBoundToAnotherValueIsRefused() external {
        BindSaltConfigHarness script = fork("other-value");
        (bytes32[] memory names, string[] memory types,) = LibTestSaltBind.expected();
        bytes memory other = abi.encode(address(0xdead), address(0xbeef));
        for (uint256 i = 0; i < names.length; i++) {
            uint256 before = vm.snapshotState();
            LibTestSaltBind.bind(vm, names[i], types[i], other);
            vm.expectRevert(abi.encodeWithSelector(RootNameBoundToOther.selector, names[i], other, block.timestamp));
            script.callPreflight();
            vm.expectRevert(abi.encodeWithSelector(RootNameBoundToOther.selector, names[i], other, block.timestamp));
            script.callAuthorBundle();
            vm.revertToState(before);
        }
    }

    function testNameBoundToItsValueAsAnotherTypeIsRefused() external {
        BindSaltConfigHarness script = fork("other-type");
        (bytes32[] memory names,, bytes[] memory values) = LibTestSaltBind.expected();
        for (uint256 i = 0; i < names.length; i++) {
            uint256 before = vm.snapshotState();
            LibTestSaltBind.bind(vm, names[i], "bytes", values[i]);
            vm.expectRevert(abi.encodeWithSelector(RootNameBoundToOther.selector, names[i], values[i], block.timestamp));
            script.callPreflight();
            vm.revertToState(before);
        }
    }

    function testSafeTheRootDoesNotApproveForConfigIsRefused() external {
        BindSaltConfigHarness script = fork("config-unapproved");
        (bytes32[] memory names,,) = LibTestSaltBind.expected();
        LibTestSaltBind.revokeConfigUnscoped(vm, SAFE);
        vm.expectRevert(abi.encodeWithSelector(SafeNotRootConfigDelegate.selector, names[0], SAFE));
        script.callPreflight();
    }

    function testSafeTheRootApprovesForAllButOneNameIsRefusedOnThatName() external {
        BindSaltConfigHarness script = fork("config-partial");
        (bytes32[] memory names,,) = LibTestSaltBind.expected();
        LibTestSaltBind.revokeConfigUnscoped(vm, SAFE);
        for (uint256 missing = 0; missing < names.length; missing++) {
            uint256 before = vm.snapshotState();
            for (uint256 i = 0; i < names.length; i++) {
                if (i != missing) LibTestSaltBind.approveConfigName(vm, names[i], SAFE);
            }
            vm.expectRevert(abi.encodeWithSelector(SafeNotRootConfigDelegate.selector, names[missing], SAFE));
            script.callPreflight();
            vm.revertToState(before);
        }
    }

    function testBindLandsFromASafeTheRootApprovesForEachNameAlone() external {
        BindSaltConfigHarness script = fork("config-scoped");
        (bytes32[] memory names,,) = LibTestSaltBind.expected();
        LibTestSaltBind.revokeConfigUnscoped(vm, SAFE);
        for (uint256 i = 0; i < names.length; i++) {
            LibTestSaltBind.approveConfigName(vm, names[i], SAFE);
        }
        script.callPreflight();
        LibSafeFork.executeBundle(vm, Safe(payable(SAFE)), script.callAuthorBundle());
        assertAllBoundAt(block.timestamp);
        assertRecordedNow();
        script.callAssertPostState();
    }

    function testSafeTheRootDoesNotApproveForTheSaltLineIsRefused() external {
        BindSaltConfigHarness script = fork("line-unapproved");
        LibTestSaltBind.revokeMigrationUnscoped(vm, SAFE);
        vm.expectRevert(abi.encodeWithSelector(SaltLineWriterNotApproved.selector, SAFE));
        script.callPreflight();
    }

    function testBindLandsFromASafeTheRootApprovesForTheSaltNamespaceAlone() external {
        BindSaltConfigHarness script = fork("line-scoped");
        LibTestSaltBind.revokeMigrationUnscoped(vm, SAFE);
        LibTestSaltBind.approveSaltLine(vm, SAFE);
        script.callPreflight();
        LibSafeFork.executeBundle(vm, Safe(payable(SAFE)), script.callAuthorBundle());
        assertAllBoundAt(block.timestamp);
        assertRecordedNow();
        script.callAssertPostState();
    }

    function testSaltLinePastGenesisIsRefused() external {
        BindSaltConfigHarness script = fork("line-advanced");
        bytes32 other = keccak256("another salt migration");
        LibTestSaltBind.record(vm, SAFE, other, MIGRATION_HEAD_GENESIS);
        vm.expectRevert(abi.encodeWithSelector(UnexpectedMigrationLine.selector, other));
        script.callPreflight();
    }

    function testArtifactIsTheChainsJsonUnderOut() external {
        BindSaltConfigHarness script = new BindSaltConfigHarness("path");
        vm.chainId(1);
        assertEq(script.callScriptArtifactPath(), "out/20261205-bind-salt-config-1.json");
    }
}
