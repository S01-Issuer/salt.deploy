// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {Enum} from "safe-global-safe-smart-account-1.4.1-3/contracts/common/Enum.sol";
import {IRegistryDelegatesV3} from "rain-deploy-0.1.62/src/interface/IRegistryDelegatesV3.sol";
import {LibMigrationRegistry} from "rain-deploy-0.1.62/src/lib/LibMigrationRegistry.sol";
import {LibMigrationRegistryDeploy} from "rain-deploy-0.1.62/src/generated/LibMigrationRegistryDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.62/src/lib/LibRegistryAuthority.sol";
import {LibRegistryDelegates} from "rain-deploy-0.1.62/src/lib/LibRegistryDelegates.sol";
import {LibRainDeploy, SupportedNetwork} from "rain-deploy-0.1.62/src/lib/LibRainDeploy.sol";
import {SafeTx} from "rain-deploy-0.1.62/src/lib/LibSafeTx.sol";

import {ScriptDeclaration} from "rain-deploy-0.1.62/src/interface/IMigrationScript.sol";

/// @notice The salt line is not at the head a migration is applied onto: the migration is already recorded, or its
/// predecessor is not.
/// @param head The line's head.
error UnexpectedMigrationLine(bytes32 head);

/// @notice The registry would not let the account write the salt line, so the record would revert.
/// @param delegate The account.
error SaltLineWriterNotApproved(address delegate);

/// @notice After the bundle, the migration's record is not the one the bundle wrote.
/// @param migration The migration.
/// @param expected The moment the bundle records.
/// @param actual The moment the registry answers.
error RecordMismatch(bytes32 migration, uint256 expected, uint256 actual);

/// @notice After the bundle, the salt line does not end at the bundle's record.
/// @param head The line's head.
error LineHeadMismatch(bytes32 head);

/// @title LibSaltMigrations
/// @notice The ids under which this repo's scripts record what they applied in `rain-deploy`'s `MigrationRegistry`,
/// and the calls that write and read those records.
///
/// Every record is on the salt line: writer `LibRegistryAuthority.ROOT_AUTHORITY`, namespace `NAMESPACE`, written by
/// the root's delegates for `NAMESPACE` or unscoped. A record is the last call of the bundle that makes the change,
/// so the record and the change land atomically.
library LibSaltMigrations {
    /// @notice The namespace every salt.deploy record is written in.
    bytes32 internal constant NAMESPACE = keccak256("salt.deploy");

    /// @notice `script/20261205-bind-salt-config.s.sol`: every salt ConfigRegistry binding under the root.
    bytes32 internal constant BIND_SALT_CONFIG = keccak256("script/20261205-bind-salt-config.s.sol");

    /// @notice `script/20261207-grant-salt-safe-roles.s.sol`: the salt Safe's DEPOSIT, WITHDRAW and CERTIFY on the
    /// authoriser clone.
    bytes32 internal constant GRANT_SALT_SAFE_ROLES = keccak256("script/20261207-grant-salt-safe-roles.s.sol");

    /// @notice The registry call that writes `declared`'s record, sent by a root delegate for `NAMESPACE` or
    /// unscoped. Verifies the registry's code hash first.
    /// @param declared The declaration.
    /// @return The CALL that writes the record.
    function recordTx(ScriptDeclaration memory declared) internal view returns (SafeTx memory) {
        (address registry, bytes memory data) = LibMigrationRegistry.applyMigrationV4Call(
            LibRegistryAuthority.ROOT_AUTHORITY,
            NAMESPACE,
            declared.id,
            LibMigrationRegistry.onto(LibRegistryAuthority.ROOT_AUTHORITY, NAMESPACE, declared.onto),
            ""
        );
        return SafeTx({to: registry, value: 0, data: data, operation: Enum.Operation.Call});
    }

    /// @notice The bundle of `declared`'s record alone.
    /// @param declared The declaration.
    /// @return The one transaction.
    function recordOnlyBundle(ScriptDeclaration memory declared) internal view returns (SafeTx[] memory) {
        SafeTx[] memory txs = new SafeTx[](1);
        txs[0] = recordTx(declared);
        return txs;
    }

    /// @notice Reverts unless `declared` is the salt line's next record and `delegate` may write it.
    /// @param declared The declaration.
    /// @param delegate The account that writes the record.
    function assertNext(ScriptDeclaration memory declared, address delegate) internal view {
        bytes32 lineHead = head();
        if (lineHead != declared.onto) revert UnexpectedMigrationLine(lineHead);
        if (!approved(delegate)) revert SaltLineWriterNotApproved(delegate);
    }

    /// @notice Reverts unless `declared` was recorded in this block and heads the salt line.
    /// @param declared The declaration.
    function assertRecorded(ScriptDeclaration memory declared) internal view {
        uint256 record = applied(declared.id);
        // forge-lint: disable-next-line(block-timestamp)
        if (record != block.timestamp) revert RecordMismatch(declared.id, block.timestamp, record);
        bytes32 lineHead = head();
        if (lineHead != declared.id) revert LineHeadMismatch(lineHead);
    }

    /// @notice Whether the registry lets `delegate` write the salt line. Verifies the registry's code hash first.
    /// @param delegate The account asked about.
    /// @return True when `delegate` may write the salt line.
    function approved(address delegate) internal view returns (bool) {
        LibMigrationRegistry.checkCodeHash();
        return LibRegistryDelegates.approved(
            IRegistryDelegatesV3(LibMigrationRegistryDeploy.MIGRATION_REGISTRY_DEPLOYED_ADDRESS),
            LibRegistryAuthority.ROOT_AUTHORITY,
            NAMESPACE,
            delegate
        );
    }

    /// @notice When `migration` was recorded on the salt line, or zero.
    /// @param migration The migration id.
    /// @return The recorded moment, or zero.
    function applied(bytes32 migration) internal view returns (uint256) {
        return LibMigrationRegistry.appliedV5(LibRegistryAuthority.ROOT_AUTHORITY, NAMESPACE, migration);
    }

    /// @notice The salt line's head, or `MIGRATION_HEAD_GENESIS`.
    /// @return The head.
    function head() internal view returns (bytes32) {
        return LibMigrationRegistry.headV5(LibRegistryAuthority.ROOT_AUTHORITY, NAMESPACE);
    }

    /// @notice Every chain with a salt line: Ethereum.
    /// @return The networks, in manifest order.
    function lineNetworks() internal pure returns (SupportedNetwork[] memory) {
        string[] memory networks = new string[](1);
        networks[0] = LibRainDeploy.ETHEREUM;
        return LibRainDeploy.declaredNetworkConfigs(networks);
    }
}
