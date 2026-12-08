// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.53/src/lib/LibRegistryAuthority.sol";
import {
    RegistryBeaconOnNetwork,
    RegistryBeaconProxyParams
} from "rain-factory-0.2.30/src/lib/LibRainDeployRegistryBeaconProxy.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_ADDRESS
} from "rain-factory-deploy-0.2.19/src/generated/candidate/CloneFactory.sol";
import {DEPLOYED_ADDRESS as CONFIG_REGISTRY_ADDRESS} from "rain-deploy-0.1.53/src/generated/0_1_29/ConfigRegistry.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V4_TAG,
    OffchainAssetReceiptVaultConfigV4
} from "rain-vats-0.2.32/src/interface/IOffchainAssetReceiptVaultV2.sol";
import {LibSaltTokenParams} from "../../../src/lib/LibSaltTokenParams.sol";
import {TokenConfig} from "../../../src/lib/LibSaltTokenConfig.sol";
import {LibSaltReceiptVaultDeploy} from "../../../src/lib/LibSaltReceiptVaultDeploy.sol";
import {LibSaltReceiptVaultBeaconDeploy} from "../../../src/lib/LibSaltReceiptVaultBeaconDeploy.sol";

contract LibSaltTokenParamsTest is Test {
    function config() internal pure returns (TokenConfig memory) {
        return TokenConfig({name: "Token Name", symbol: "TSYM"});
    }

    function chainIds() internal pure returns (uint256[] memory ids) {
        ids = new uint256[](2);
        ids[0] = 1;
        ids[1] = 8453;
    }

    /// The token is a root-authority registry beacon proxy of the vault beacon, made by the clone factory against the
    /// config registry, with a zero salt because the factory's effective salt already hashes `data`.
    function testTokenParamFields() external pure {
        RegistryBeaconProxyParams memory p = LibSaltTokenParams.tokenParam(config(), chainIds(), hex"6000");
        assertEq(p.factory, CLONE_FACTORY_ADDRESS);
        assertEq(p.registry, CONFIG_REGISTRY_ADDRESS);
        assertEq(p.authority, LibRegistryAuthority.ROOT_AUTHORITY);
        assertEq(p.beaconName, keccak256("s01.salt.vault-beacon.v1"));
        assertEq(p.salt, bytes32(0));
        assertEq(p.data, LibSaltTokenParams.tokenData(config()));
        assertEq(p.beaconPerNetwork.length, 2);
    }

    /// Each network gets the vault beacon serving the vault implementation, and the given proxy code.
    function testTokenBeaconPerNetwork() external pure {
        bytes memory proxyCode = hex"60016002";
        uint256[] memory ids = chainIds();
        RegistryBeaconOnNetwork[] memory entries = LibSaltTokenParams.tokenBeaconPerNetwork(ids, proxyCode);
        assertEq(entries.length, ids.length);
        for (uint256 i = 0; i < ids.length; i++) {
            assertEq(entries[i].chainId, ids[i]);
            assertEq(entries[i].beacon, LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS);
            assertEq(entries[i].codeHash, LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_CODEHASH);
            assertTrue(entries[i].codeHash != bytes32(0));
            assertEq(entries[i].implementation, LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS);
            assertEq(entries[i].proxyRuntimeCode, proxyCode);
            assertEq(entries[i].proxyCodeHash, keccak256(proxyCode));
        }
    }

    /// The init data is the V4 tag and a config naming the token, the root authority, the SALT registry bindings,
    /// no metadata, and the SALT domain.
    function testTokenData() external pure {
        (bytes32 tag, OffchainAssetReceiptVaultConfigV4 memory c) =
            abi.decode(LibSaltTokenParams.tokenData(config()), (bytes32, OffchainAssetReceiptVaultConfigV4));
        assertEq(tag, OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V4_TAG);
        assertTrue(tag != bytes32(0));
        assertEq(c.name, "Token Name");
        assertEq(c.symbol, "TSYM");
        assertEq(c.authority, LibRegistryAuthority.ROOT_AUTHORITY);
        assertTrue(c.authority != address(0));
        assertEq(c.rbacName, keccak256("s01.salt.rbac.v1"));
        assertEq(c.receiptBeaconName, keccak256("s01.salt.receipt-beacon.v1"));
        assertEq(c.metadata, "");
        assertEq(c.domainConfig, abi.encode(keccak256("s01.salt.0")));
    }
}
