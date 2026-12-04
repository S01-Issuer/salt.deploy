// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2026 S01 Issuer GmbH
pragma solidity ^0.8.25;

import {LibConfigRegistry} from "rain-deploy-0.1.47/src/lib/LibConfigRegistry.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.47/src/lib/LibRegistryAuthority.sol";
import {
    INITIAL_ADMIN_VALUE_TYPE_HASH,
    NonCanonicalInitialAdmin
} from "rain-vats-0.2.27/src/concrete/authorize/OffchainAssetReceiptVaultAuthorizerV1.sol";

address constant SALT_SAFE = 0x827e0C61917086c464b6844411636C377Fcc5dA3;

library LibSaltConfig {
    bytes32 internal constant VAULT_BEACON_NAME = keccak256("salt.vault-beacon.v1");
    bytes32 internal constant RECEIPT_BEACON_NAME = keccak256("salt.receipt-beacon.v1");
    /// `abi.encode(address,address)` = (owner, authorizer).
    bytes32 internal constant RBAC_NAME = keccak256("salt.rbac.v1");
    bytes32 internal constant BEACON_INITIAL_OWNER_NAME = keccak256("salt.beacon-initial-owner.v1");
    bytes32 internal constant AUTHORISER_INITIAL_ADMIN_NAME = keccak256("salt.authoriser-initial-admin.v1");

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
        if (value.length != 0x20 || abi.decode(value, (uint256)) >> 160 != 0) {
            revert NonCanonicalInitialAdmin(LibRegistryAuthority.ROOT_AUTHORITY, AUTHORISER_INITIAL_ADMIN_NAME);
        }
        return abi.decode(value, (address));
    }
}
