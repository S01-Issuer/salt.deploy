// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {LibRegistryAuthority} from "rain-deploy-0.1.50/src/lib/LibRegistryAuthority.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_AUTHORIZER_V1_CONFIG_V2_TAG,
    OffchainAssetReceiptVaultAuthorizerV1ConfigV2
} from "rain-vats-0.2.31/src/concrete/authorize/OffchainAssetReceiptVaultAuthorizerV1.sol";
import {
    LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy
} from "./LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.sol";
import {LibSaltConfig} from "./LibSaltConfig.sol";

bytes32 constant SALT_AUTHORISER_CLONE_SALT = keccak256("s01.salt.authoriser.v1");

/// @notice The init data names the registry binding of the initial admin, not the admin, so the clone address is the
/// same on every chain.
library LibSaltAuthoriserClone {
    function implementation() internal pure returns (address) {
        return LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.SALT_AUTHORIZER_DEPLOYED_ADDRESS;
    }

    function cloneData() internal pure returns (bytes memory) {
        return abi.encode(
            OFFCHAIN_ASSET_RECEIPT_VAULT_AUTHORIZER_V1_CONFIG_V2_TAG,
            OffchainAssetReceiptVaultAuthorizerV1ConfigV2({
                authority: LibRegistryAuthority.ROOT_AUTHORITY,
                initialAdminName: LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME
            })
        );
    }
}
