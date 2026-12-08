// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {RootLineRecordScriptTest} from "rain-deploy-0.1.53/src/abstract/RootLineRecordScriptTest.sol";
import {ScriptDeclaration} from "rain-deploy-0.1.53/src/interface/IMigrationScript.sol";
import {SafeTx} from "rain-deploy-0.1.53/src/lib/LibSafeTx.sol";
import {LibSafeInvariants} from "s01-governance-0.1.1/src/lib/LibSafeInvariants.sol";

import {
    LibSaltMigrations,
    LineHeadMismatch,
    RecordMismatch,
    SaltLineWriterNotApproved,
    UnexpectedMigrationLine
} from "../../src/lib/LibSaltMigrations.sol";
import {LibTestSaltBind} from "../lib/LibTestSaltBind.sol";

/// @title SaltRootLineRecordScriptTest
/// @notice The salt line under the S01 governance Safe.
abstract contract SaltRootLineRecordScriptTest is RootLineRecordScriptTest {
    function head() internal view override returns (bytes32) {
        return LibSaltMigrations.head();
    }

    function applied(bytes32 record) internal view override returns (uint256) {
        return LibSaltMigrations.applied(record);
    }

    function recordTx(ScriptDeclaration memory declaration) internal view override returns (SafeTx memory) {
        return LibSaltMigrations.recordTx(declaration);
    }

    function record(address safe, bytes32 id, bytes32 onto) internal override {
        LibTestSaltBind.record(vm, safe, id, onto);
    }

    function revokeLine(address safe) internal override {
        LibTestSaltBind.revokeSaltLine(vm, safe);
    }

    function safeAddress() internal view override returns (address) {
        return LibSafeInvariants.safeForChainId(block.chainid);
    }

    function unexpectedLineRefusal(bytes32 lineHead) internal pure override returns (bytes memory) {
        return abi.encodeWithSelector(UnexpectedMigrationLine.selector, lineHead);
    }

    function writerNotApprovedRefusal(address safe) internal pure override returns (bytes memory) {
        return abi.encodeWithSelector(SaltLineWriterNotApproved.selector, safe);
    }

    function recordMismatchRefusal(bytes32 id, uint256 expected, uint256 actual)
        internal
        pure
        override
        returns (bytes memory)
    {
        return abi.encodeWithSelector(RecordMismatch.selector, id, expected, actual);
    }

    function lineHeadMismatchRefusal(bytes32 lineHead) internal pure override returns (bytes memory) {
        return abi.encodeWithSelector(LineHeadMismatch.selector, lineHead);
    }
}
