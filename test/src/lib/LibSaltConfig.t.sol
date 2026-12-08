// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {LibRainDeploy} from "rain-deploy-0.1.53/src/lib/LibRainDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.53/src/lib/LibRegistryAuthority.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_AUTHORIZER_V1_CONFIG_V2_TAG,
    OffchainAssetReceiptVaultAuthorizerV1ConfigV2
} from "rain-vats-0.2.32/src/concrete/authorize/OffchainAssetReceiptVaultAuthorizerV1.sol";
import {LibSaltConfig} from "../../../src/lib/LibSaltConfig.sol";
import {LibSaltAuthoriserClone, SALT_AUTHORISER_CLONE_SALT} from "../../../src/lib/LibSaltAuthoriserClone.sol";
import {LibSaltTokenConfig, TokenConfig} from "../../../src/lib/LibSaltTokenConfig.sol";
import {LibSaltDeployNetworks} from "../../../src/lib/LibSaltDeployNetworks.sol";
import {
    LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy
} from "../../../src/lib/LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.sol";

contract LibSaltConfigTest is Test {
    /// The registry binding names are the published `s01.salt.*` keys the bind script writes and the contracts read.
    function testRegistryNames() external pure {
        assertEq(LibSaltConfig.VAULT_BEACON_NAME, keccak256("s01.salt.vault-beacon.v1"));
        assertEq(LibSaltConfig.RECEIPT_BEACON_NAME, keccak256("s01.salt.receipt-beacon.v1"));
        assertEq(LibSaltConfig.RBAC_NAME, keccak256("s01.salt.rbac.v1"));
        assertEq(LibSaltConfig.BEACON_INITIAL_OWNER_NAME, keccak256("s01.salt.beacon-initial-owner.v1"));
        assertEq(LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME, keccak256("s01.salt.authoriser-initial-admin.v1"));
        assertEq(LibSaltConfig.SALT_DOMAIN, keccak256("s01.salt.0"));
    }

    /// The authoriser clone is a clone of the SALT authoriser, initialised to read its admin from the root
    /// authority's initial-admin binding, at the `s01.salt.authoriser.v1` salt.
    function testAuthoriserClone() external pure {
        assertEq(
            LibSaltAuthoriserClone.implementation(),
            LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.SALT_AUTHORIZER_DEPLOYED_ADDRESS
        );
        assertEq(SALT_AUTHORISER_CLONE_SALT, keccak256("s01.salt.authoriser.v1"));
        (bytes32 tag, OffchainAssetReceiptVaultAuthorizerV1ConfigV2 memory c) =
            abi.decode(LibSaltAuthoriserClone.cloneData(), (bytes32, OffchainAssetReceiptVaultAuthorizerV1ConfigV2));
        assertEq(tag, OFFCHAIN_ASSET_RECEIPT_VAULT_AUTHORIZER_V1_CONFIG_V2_TAG);
        assertEq(c.authority, LibRegistryAuthority.ROOT_AUTHORITY);
        assertEq(c.initialAdminName, keccak256("s01.salt.authoriser-initial-admin.v1"));
    }

    /// One SALT token: Tokenized SALT Credit Notes, tSALT.
    function testTokenConfigs() external pure {
        TokenConfig[] memory configs = LibSaltTokenConfig.saltTokenConfigs();
        assertEq(configs.length, 1);
        assertEq(configs[0].name, "Tokenized SALT Credit Notes");
        assertEq(configs[0].symbol, "tSALT");
    }

    /// SALT deploys to Ethereum only.
    function testDeploymentNetworks() external pure {
        string[] memory networks = LibSaltDeployNetworks.deploymentNetworks();
        assertEq(networks.length, 1);
        assertEq(networks[0], "ethereum");
        assertEq(networks[0], LibRainDeploy.ETHEREUM);
    }
}
