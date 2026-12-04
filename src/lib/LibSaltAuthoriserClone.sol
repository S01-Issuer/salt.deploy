// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {LibICloneableFactoryV5} from "rain-factory-0.2.24/src/lib/LibICloneableFactoryV5.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_ADDRESS
} from "rain-factory-deploy-0.2.15/src/generated/0_1_15/CloneFactory.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.47/src/lib/LibRegistryAuthority.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_AUTHORIZER_V1_CONFIG_V2_TAG,
    OffchainAssetReceiptVaultAuthorizerV1ConfigV2
} from "rain-vats-0.2.27/src/concrete/authorize/OffchainAssetReceiptVaultAuthorizerV1.sol";
import {LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy} from "./LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.sol";
import {LibSaltConfig} from "./LibSaltConfig.sol";

bytes32 constant SALT_AUTHORISER_CLONE_SALT = keccak256("salt.authoriser.v1");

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

    function cloneDeployedAddress() internal pure returns (address) {
        return LibICloneableFactoryV5.predictCloneAddress(
            CLONE_FACTORY_ADDRESS,
            implementation(),
            LibICloneableFactoryV5.effectiveOpenSalt(SALT_AUTHORISER_CLONE_SALT, cloneData())
        );
    }
}
