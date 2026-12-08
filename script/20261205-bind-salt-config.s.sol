// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Safe} from "safe-global-safe-smart-account-1.4.1-3/contracts/Safe.sol";
import {SafeBundleScript} from "rain-deploy-0.1.53/src/abstract/SafeBundleScript.sol";
import {SafeQueueBundleScript} from "rain-deploy-0.1.53/src/abstract/SafeQueueBundleScript.sol";
import {MIGRATION_HEAD_GENESIS} from "rain-deploy-0.1.53/src/interface/IMigrationRegistryV5.sol";
import {IConfigRegistryV5} from "rain-deploy-0.1.53/src/interface/IConfigRegistryV5.sol";
import {LibConfigRegistry} from "rain-deploy-0.1.53/src/lib/LibConfigRegistry.sol";
import {LibConfigRegistryDeploy} from "rain-deploy-0.1.53/src/lib/LibConfigRegistryDeploy.sol";
import {ConfigBinding} from "rain-deploy-0.1.53/src/lib/LibConfigRegistryRegister.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.53/src/lib/LibRegistryAuthority.sol";
import {LibRegistryDelegates} from "rain-deploy-0.1.53/src/lib/LibRegistryDelegates.sol";
import {LibRootConfigBinding} from "rain-deploy-0.1.53/src/lib/LibRootConfigBinding.sol";
import {SafeTx} from "rain-deploy-0.1.53/src/lib/LibSafeTx.sol";
import {IMigrationScript, ScriptDeclaration} from "rain-deploy-0.1.53/src/interface/IMigrationScript.sol";
import {LibSafeInvariants} from "s01-governance-0.1.1/src/lib/LibSafeInvariants.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE,
    OffchainAssetReceiptVaultRbacV1
} from "rain-vats-0.2.32/src/lib/LibOffchainAssetReceiptVaultRbac.sol";
import {IAuthorizeV1} from "rain-vats-0.2.32/src/interface/IAuthorizeV1.sol";

import {DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS} from "../src/generated/candidate/SaltAuthorizerClone.sol";
import {LibSaltConfig} from "../src/lib/LibSaltConfig.sol";
import {LibSaltMigrations} from "../src/lib/LibSaltMigrations.sol";
import {LibSaltReceiptBeaconDeploy} from "../src/lib/LibSaltReceiptBeaconDeploy.sol";
import {LibSaltReceiptVaultBeaconDeploy} from "../src/lib/LibSaltReceiptVaultBeaconDeploy.sol";

/// @notice The root authority has not approved the Safe to bind `name`.
/// @param name The config name.
/// @param safe The Safe.
error SafeNotRootConfigDelegate(bytes32 name, address safe);

/// @notice After the bundle, `name` is not bound under the root to its salt value.
/// @param name The config name.
/// @param value The bound value.
/// @param registeredAt When it was bound.
error SaltConfigBindingMismatch(bytes32 name, bytes value, uint256 registeredAt);

/// @notice This script's declaration on the salt line, its first record.
/// @return The declaration.
function bindSaltConfigDeclaration() pure returns (ScriptDeclaration memory) {
    return ScriptDeclaration({id: LibSaltMigrations.BIND_SALT_CONFIG, onto: MIGRATION_HEAD_GENESIS});
}

/// @title BindSaltConfig
/// @notice Authors the Ethereum governance Safe bundle that binds every `LibSaltConfig` name under the root authority,
/// as the root's approved delegate, skipping each name already bound to its salt value, and records
/// `LibSaltMigrations.BIND_SALT_CONFIG` as the first migration on the salt line. A name bound to any other value is
/// refused.
contract BindSaltConfig is SafeQueueBundleScript, IMigrationScript {
    /// @inheritdoc IMigrationScript
    function declaration(uint256) external pure returns (ScriptDeclaration memory) {
        return bindSaltConfigDeclaration();
    }

    /// @inheritdoc SafeBundleScript
    function bundleName() internal pure override returns (string memory) {
        return "SALT: bind the salt config";
    }

    /// @inheritdoc SafeBundleScript
    function artifactPath() internal view virtual override returns (string memory) {
        return string.concat("out/20261205-bind-salt-config-", vm.toString(block.chainid), ".json");
    }

    /// @inheritdoc SafeBundleScript
    function safe() internal view override returns (Safe) {
        return Safe(payable(LibSafeInvariants.safeForChainId(block.chainid)));
    }

    /// @notice Every salt name and the binding it must hold, positionally paired.
    /// @return The names.
    /// @return The bindings.
    function bindings() internal view returns (bytes32[] memory, ConfigBinding[] memory) {
        bytes32[] memory names = new bytes32[](5);
        ConfigBinding[] memory values = new ConfigBinding[](5);
        names[0] = LibSaltConfig.BEACON_INITIAL_OWNER_NAME;
        values[0] = ConfigBinding("", "address", abi.encode(LibSafeInvariants.safeForChainId(block.chainid)), "");
        names[1] = LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME;
        values[1] = ConfigBinding("", "address", abi.encode(LibSafeInvariants.safeForChainId(block.chainid)), "");
        names[2] = LibSaltConfig.RBAC_NAME;
        values[2] = ConfigBinding(
            "",
            OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE,
            abi.encode(
                OffchainAssetReceiptVaultRbacV1({
                    owner: LibSafeInvariants.safeForChainId(block.chainid),
                    authorizer: IAuthorizeV1(SALT_AUTHORIZER_CLONE_ADDRESS)
                })
            ),
            ""
        );
        names[3] = LibSaltConfig.RECEIPT_BEACON_NAME;
        values[3] = ConfigBinding(
            "", "address", abi.encode(LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_ADDRESS), ""
        );
        names[4] = LibSaltConfig.VAULT_BEACON_NAME;
        values[4] = ConfigBinding(
            "", "address", abi.encode(LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS), ""
        );
        return (names, values);
    }

    /// @inheritdoc SafeBundleScript
    function preflight() internal view override {
        LibConfigRegistry.checkCodeHash();
        address bundleSafe = LibSafeInvariants.assertActiveChainGovernanceSafe(block.chainid);
        LibSaltMigrations.assertNext(bindSaltConfigDeclaration(), bundleSafe);
        IConfigRegistryV5 registry = IConfigRegistryV5(LibConfigRegistryDeploy.CONFIG_REGISTRY_DEPLOYED_ADDRESS);
        (bytes32[] memory names, ConfigBinding[] memory values) = bindings();
        for (uint256 i = 0; i < names.length; i++) {
            if (!LibRegistryDelegates.approved(registry, LibRegistryAuthority.ROOT_AUTHORITY, names[i], bundleSafe)) {
                revert SafeNotRootConfigDelegate(names[i], bundleSafe);
            }
            LibRootConfigBinding.needsBinding(names[i], values[i]);
        }
    }

    /// @inheritdoc SafeBundleScript
    function authorBundle() internal view override returns (SafeTx[] memory) {
        (bytes32[] memory names, ConfigBinding[] memory values) = bindings();
        bool[] memory needed = new bool[](names.length);
        uint256 count = 0;
        for (uint256 i = 0; i < names.length; i++) {
            needed[i] = LibRootConfigBinding.needsBinding(names[i], values[i]);
            if (needed[i]) count++;
        }
        if (count == 0) return LibSaltMigrations.recordOnlyBundle(bindSaltConfigDeclaration());
        SafeTx[] memory txs = new SafeTx[](count + 1);
        uint256 j = 0;
        for (uint256 i = 0; i < names.length; i++) {
            if (needed[i]) txs[j++] = LibRootConfigBinding.registerTx(names[i], values[i]);
        }
        txs[j] = LibSaltMigrations.recordTx(bindSaltConfigDeclaration());
        return txs;
    }

    /// @inheritdoc SafeBundleScript
    function assertPostState() internal view override {
        (bytes32[] memory names, ConfigBinding[] memory values) = bindings();
        for (uint256 i = 0; i < names.length; i++) {
            (bool isBound, bytes memory value, uint256 registeredAt) = LibRootConfigBinding.bound(names[i], values[i]);
            if (!isBound) revert SaltConfigBindingMismatch(names[i], value, registeredAt);
        }
        LibSaltMigrations.assertRecorded(bindSaltConfigDeclaration());
        LibSafeInvariants.assertGovernanceSafePolicy(safe());
    }
}
