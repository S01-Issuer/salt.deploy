// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {DeployDependency, LibRainDeploy, NetworkDependency} from "rain-deploy-0.1.62/src/lib/LibRainDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.62/src/lib/LibRegistryAuthority.sol";
import {
    RegistryBeaconOnNetwork,
    RegistryBeaconProxyParams
} from "rain-factory-0.2.40/src/lib/LibRainDeployRegistryBeaconProxy.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_ADDRESS,
    BYTECODE_HASH as CLONE_FACTORY_CODEHASH
} from "rain-factory-deploy-0.2.29/src/generated/0_2_5/CloneFactory.sol";
import {
    DEPLOYED_ADDRESS as CONFIG_REGISTRY_ADDRESS,
    BYTECODE_HASH as CONFIG_REGISTRY_CODEHASH
} from "rain-deploy-0.1.62/src/generated/0_1_29/ConfigRegistry.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V4_TAG,
    OffchainAssetReceiptVaultConfigV4
} from "rain-vats-0.2.44/src/interface/IOffchainAssetReceiptVaultV2.sol";
import {BYTECODE_HASH as SALT_RECEIPT_VAULT_CODEHASH} from "../generated/candidate/SaltReceiptVault.sol";
import {
    BYTECODE_HASH as SALT_RECEIPT_VAULT_BEACON_CODEHASH
} from "../generated/candidate/SaltReceiptVaultBeacon.sol";
import {BYTECODE_HASH as SALT_RECEIPT_BEACON_CODEHASH} from "../generated/candidate/SaltReceiptBeacon.sol";
import {
    DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS,
    BYTECODE_HASH as SALT_AUTHORIZER_CLONE_CODEHASH
} from "../generated/candidate/SaltAuthorizerClone.sol";
import {LibSaltReceiptVaultDeploy} from "./LibSaltReceiptVaultDeploy.sol";
import {LibSaltReceiptVaultBeaconDeploy} from "./LibSaltReceiptVaultBeaconDeploy.sol";
import {LibSaltReceiptBeaconDeploy} from "./LibSaltReceiptBeaconDeploy.sol";
import {LibSaltBeaconPerNetwork} from "./LibSaltBeaconPerNetwork.sol";
import {LibSaltConfig} from "./LibSaltConfig.sol";
import {LibSaltDeployNetworks} from "./LibSaltDeployNetworks.sol";
import {TokenConfig} from "./LibSaltTokenConfig.sol";

/// @title LibSaltTokenParams
/// @notice The registry beacon proxy params a SALT token suite deploys from.
library LibSaltTokenParams {
    /// @param config The token's name and symbol.
    /// @param chainIds The networks.
    /// @param proxyRuntimeCode The token proxy's runtime code.
    function tokenParam(TokenConfig memory config, uint256[] memory chainIds, bytes memory proxyRuntimeCode)
        internal
        pure
        returns (RegistryBeaconProxyParams memory)
    {
        return RegistryBeaconProxyParams({
            factory: CLONE_FACTORY_ADDRESS,
            registry: CONFIG_REGISTRY_ADDRESS,
            authority: LibRegistryAuthority.ROOT_AUTHORITY,
            beaconName: LibSaltConfig.VAULT_BEACON_NAME,
            beaconPerNetwork: tokenBeaconPerNetwork(chainIds, proxyRuntimeCode),
            data: tokenData(config),
            // The clone factory's effective salt already hashes `data`.
            salt: bytes32(0)
        });
    }

    /// @notice The vault beacon is Zoltu-deployed, so it is at one address with one code hash on every network.
    /// @param chainIds The networks.
    /// @param proxyRuntimeCode The token proxy's runtime code.
    function tokenBeaconPerNetwork(uint256[] memory chainIds, bytes memory proxyRuntimeCode)
        internal
        pure
        returns (RegistryBeaconOnNetwork[] memory)
    {
        return LibSaltBeaconPerNetwork.everywhere(
            chainIds,
            LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS,
            LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_CODEHASH,
            LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS,
            proxyRuntimeCode
        );
    }

    /// @notice `abi.encode(OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V4_TAG, config)` for the SALT vault.
    /// @param config The token's name and symbol.
    function tokenData(TokenConfig memory config) internal pure returns (bytes memory) {
        return abi.encode(
            OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V4_TAG,
            OffchainAssetReceiptVaultConfigV4({
                name: config.name,
                symbol: config.symbol,
                authority: LibRegistryAuthority.ROOT_AUTHORITY,
                rbacName: LibSaltConfig.RBAC_NAME,
                receiptBeaconName: LibSaltConfig.RECEIPT_BEACON_NAME,
                metadata: "",
                domainConfig: abi.encode(LibSaltConfig.SALT_DOMAIN)
            })
        );
    }

    /// @notice What the token's `initialize` calls: the factory and registry, the receipt beacon it binds the receipt
    /// to, the authoriser clone the RBAC binding names, the vault beacon it binds, and the vault implementation that
    /// beacon points at.
    function tokenDependencies() internal pure returns (NetworkDependency[] memory) {
        DeployDependency[] memory dependencies = new DeployDependency[](6);
        dependencies[0] =
            DeployDependency({deployedAddress: CLONE_FACTORY_ADDRESS, codeHash: CLONE_FACTORY_CODEHASH});
        dependencies[1] =
            DeployDependency({deployedAddress: CONFIG_REGISTRY_ADDRESS, codeHash: CONFIG_REGISTRY_CODEHASH});
        dependencies[2] = DeployDependency({
            deployedAddress: LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_ADDRESS,
            codeHash: SALT_RECEIPT_BEACON_CODEHASH
        });
        dependencies[3] = DeployDependency({
            deployedAddress: SALT_AUTHORIZER_CLONE_ADDRESS, codeHash: SALT_AUTHORIZER_CLONE_CODEHASH
        });
        dependencies[4] = DeployDependency({
            deployedAddress: LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS,
            codeHash: SALT_RECEIPT_VAULT_CODEHASH
        });
        dependencies[5] = DeployDependency({
            deployedAddress: LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS,
            codeHash: SALT_RECEIPT_VAULT_BEACON_CODEHASH
        });
        return LibRainDeploy.onNetworks(dependencies, LibSaltDeployNetworks.deploymentNetworks());
    }
}
