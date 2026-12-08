// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.53/src/lib/LibRegistryAuthority.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_AUTHORIZER_V1_CONFIG_V2_TAG,
    OffchainAssetReceiptVaultAuthorizerV1ConfigV2
} from "rain-vats-0.2.32/src/concrete/authorize/OffchainAssetReceiptVaultAuthorizerV1.sol";

import {
    DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS
} from "../../../src/generated/candidate/SaltAuthorizerClone.sol";
import {
    DEPLOYED_ADDRESS as SALT_AUTHORIZER_0_1_4_ADDRESS
} from "../../../src/generated/0_1_4/SaltOffchainAssetReceiptVaultAuthorizerV1.sol";
import {LibSaltAuthoriserClone} from "../../../src/lib/LibSaltAuthoriserClone.sol";
import {LibSaltConfig} from "../../../src/lib/LibSaltConfig.sol";

contract LibSaltAuthoriserCloneTest is Test {
    function testCloneDataNamesTheAuthoriserInitialAdminBindingUnderTheRoot() external pure {
        bytes memory data = LibSaltAuthoriserClone.cloneData();
        assertEq(data.length, 0x60, "canonical length");
        (bytes32 tag, OffchainAssetReceiptVaultAuthorizerV1ConfigV2 memory config) =
            abi.decode(data, (bytes32, OffchainAssetReceiptVaultAuthorizerV1ConfigV2));
        assertEq(tag, OFFCHAIN_ASSET_RECEIPT_VAULT_AUTHORIZER_V1_CONFIG_V2_TAG, "tag");
        assertEq(config.authority, LibRegistryAuthority.ROOT_AUTHORITY, "authority");
        assertEq(config.initialAdminName, LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME, "initial admin name");
    }

    function testCloneImplementationIsTheReleased014Authoriser() external pure {
        assertEq(LibSaltAuthoriserClone.implementation(), SALT_AUTHORIZER_0_1_4_ADDRESS);
    }

    function testCloneDeployedAddressIsTheCandidateClone() external pure {
        assertEq(LibSaltAuthoriserClone.cloneDeployedAddress(), SALT_AUTHORIZER_CLONE_ADDRESS);
    }
}
