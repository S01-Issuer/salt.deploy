// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {Vm} from "forge-std-1.17.0/src/Vm.sol";
import {IConfigRegistryV5} from "rain-deploy-0.1.62/src/interface/IConfigRegistryV5.sol";
import {IMigrationRegistryV5} from "rain-deploy-0.1.62/src/interface/IMigrationRegistryV5.sol";
import {IRegistryDelegatesV3} from "rain-deploy-0.1.62/src/interface/IRegistryDelegatesV3.sol";
import {LibConfigRegistryDeploy} from "rain-deploy-0.1.62/src/generated/LibConfigRegistryDeploy.sol";
import {LibMigrationRegistry} from "rain-deploy-0.1.62/src/lib/LibMigrationRegistry.sol";
import {LibMigrationRegistryDeploy} from "rain-deploy-0.1.62/src/generated/LibMigrationRegistryDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.62/src/lib/LibRegistryAuthority.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE,
    OffchainAssetReceiptVaultRbacV1
} from "rain-vats-0.2.44/src/lib/LibOffchainAssetReceiptVaultRbac.sol";
import {IAuthorizeV1} from "rain-vats-0.2.44/src/interface/IAuthorizeV1.sol";

import {DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS} from "../../src/generated/candidate/SaltAuthorizerClone.sol";
import {LibSaltConfig} from "../../src/lib/LibSaltConfig.sol";
import {LibSafeInvariants} from "s01-governance-0.1.3/src/lib/LibSafeInvariants.sol";
import {LibSaltMigrations} from "../../src/lib/LibSaltMigrations.sol";
import {LibSaltReceiptBeaconDeploy} from "../../src/generated/LibSaltReceiptBeaconDeploy.sol";
import {LibSaltReceiptVaultBeaconDeploy} from "../../src/generated/LibSaltReceiptVaultBeaconDeploy.sol";

/// @title LibTestSaltBind
/// @notice Ethereum at a block where the salt line is at genesis, no salt name is bound under the root, and the root
/// approves the governance Safe unscoped in both registries; and the root's writes on that fork.
library LibTestSaltBind {
    uint256 internal constant ETHEREUM_BLOCK = 26566133;

    IConfigRegistryV5 internal constant CONFIG_REGISTRY =
        IConfigRegistryV5(LibConfigRegistryDeploy.CONFIG_REGISTRY_DEPLOYED_ADDRESS);
    IRegistryDelegatesV3 internal constant MIGRATION_DELEGATES =
        IRegistryDelegatesV3(LibMigrationRegistryDeploy.MIGRATION_REGISTRY_DEPLOYED_ADDRESS);

    function select(Vm vm) internal {
        vm.createSelectFork("ethereum", ETHEREUM_BLOCK);
    }

    /// @notice Every salt name with the type and value it must be bound to.
    function expected() internal pure returns (bytes32[] memory, string[] memory, bytes[] memory) {
        bytes32[] memory names = new bytes32[](5);
        string[] memory types = new string[](5);
        bytes[] memory values = new bytes[](5);
        names[0] = LibSaltConfig.BEACON_INITIAL_OWNER_NAME;
        types[0] = "address";
        values[0] = abi.encode(LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM);
        names[1] = LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME;
        types[1] = "address";
        values[1] = abi.encode(LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM);
        names[2] = LibSaltConfig.RBAC_NAME;
        types[2] = OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE;
        values[2] = abi.encode(
            OffchainAssetReceiptVaultRbacV1({
                owner: LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM,
                authorizer: IAuthorizeV1(SALT_AUTHORIZER_CLONE_ADDRESS)
            })
        );
        names[3] = LibSaltConfig.RECEIPT_BEACON_NAME;
        types[3] = "address";
        values[3] = abi.encode(LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_ADDRESS);
        names[4] = LibSaltConfig.VAULT_BEACON_NAME;
        types[4] = "address";
        values[4] = abi.encode(LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS);
        return (names, types, values);
    }

    function bind(Vm vm, bytes32 name, string memory valueType, bytes memory value) internal {
        vm.prank(LibRegistryAuthority.ROOT_AUTHORITY);
        CONFIG_REGISTRY.registerV5(LibRegistryAuthority.ROOT_AUTHORITY, name, valueType, value, "");
    }

    function approveConfigName(Vm vm, bytes32 name, address delegate) internal {
        vm.prank(LibRegistryAuthority.ROOT_AUTHORITY);
        IRegistryDelegatesV3(address(CONFIG_REGISTRY)).approveV5(name, delegate);
    }

    function revokeConfigUnscoped(Vm vm, address delegate) internal {
        vm.prank(LibRegistryAuthority.ROOT_AUTHORITY);
        IRegistryDelegatesV3(address(CONFIG_REGISTRY)).revokeUnscopedV5(delegate);
    }

    function approveSaltLine(Vm vm, address delegate) internal {
        vm.prank(LibRegistryAuthority.ROOT_AUTHORITY);
        MIGRATION_DELEGATES.approveV5(LibSaltMigrations.NAMESPACE, delegate);
    }

    function revokeMigrationUnscoped(Vm vm, address delegate) internal {
        vm.prank(LibRegistryAuthority.ROOT_AUTHORITY);
        MIGRATION_DELEGATES.revokeUnscopedV5(delegate);
    }

    /// @notice Revokes both approvals that let `delegate` write the salt line.
    function revokeSaltLine(Vm vm, address delegate) internal {
        revokeMigrationUnscoped(vm, delegate);
        vm.prank(LibRegistryAuthority.ROOT_AUTHORITY);
        MIGRATION_DELEGATES.revokeV5(LibSaltMigrations.NAMESPACE, delegate);
    }

    function record(Vm vm, address writer, bytes32 migration, bytes32 onto) internal {
        vm.prank(writer);
        IMigrationRegistryV5(LibMigrationRegistryDeploy.MIGRATION_REGISTRY_DEPLOYED_ADDRESS)
            .applyMigrationV5(
                LibRegistryAuthority.ROOT_AUTHORITY,
                LibSaltMigrations.NAMESPACE,
                migration,
                LibMigrationRegistry.onto(LibRegistryAuthority.ROOT_AUTHORITY, LibSaltMigrations.NAMESPACE, onto),
                ""
            );
    }
}
