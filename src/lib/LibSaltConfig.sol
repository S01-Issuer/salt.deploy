// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {LibConfigRegistry} from "rain-deploy-0.1.56/src/lib/LibConfigRegistry.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.56/src/lib/LibRegistryAuthority.sol";
import {
    INITIAL_ADMIN_VALUE_TYPE_HASH,
    LibOffchainAssetReceiptVaultInitialAdmin
} from "rain-vats-0.2.36/src/lib/LibOffchainAssetReceiptVaultInitialAdmin.sol";

library LibSaltConfig {
    bytes32 internal constant VAULT_BEACON_NAME = keccak256("s01.salt.vault-beacon.v1");

    bytes32 internal constant RECEIPT_BEACON_NAME = keccak256("s01.salt.receipt-beacon.v1");

    /// `abi.encode(address,address)` = (owner, authorizer).
    bytes32 internal constant RBAC_NAME = keccak256("s01.salt.rbac.v1");

    bytes32 internal constant BEACON_INITIAL_OWNER_NAME = keccak256("s01.salt.beacon-initial-owner.v1");

    bytes32 internal constant AUTHORISER_INITIAL_ADMIN_NAME = keccak256("s01.salt.authoriser-initial-admin.v1");

    bytes32 internal constant SALT_DOMAIN = keccak256("s01.salt.0");

    function beaconInitialOwner() internal view returns (address) {
        // slither-disable-next-line unused-return
        (bytes memory value,) = LibConfigRegistry.resolve(
            LibRegistryAuthority.ROOT_AUTHORITY, BEACON_INITIAL_OWNER_NAME, keccak256("address")
        );
        return abi.decode(value, (address));
    }

    function authoriserInitialAdmin() internal view returns (address) {
        // slither-disable-next-line unused-return
        (bytes memory value,) = LibConfigRegistry.resolve(
            LibRegistryAuthority.ROOT_AUTHORITY, AUTHORISER_INITIAL_ADMIN_NAME, INITIAL_ADMIN_VALUE_TYPE_HASH
        );
        return LibOffchainAssetReceiptVaultInitialAdmin.decodeCanonical(
            LibRegistryAuthority.ROOT_AUTHORITY, AUTHORISER_INITIAL_ADMIN_NAME, value
        );
    }
}
