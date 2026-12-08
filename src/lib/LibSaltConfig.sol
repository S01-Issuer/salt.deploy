// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {LibConfigRegistry} from "rain-deploy-0.1.53/src/lib/LibConfigRegistry.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.53/src/lib/LibRegistryAuthority.sol";
import {
    INITIAL_ADMIN_VALUE_TYPE_HASH,
    NonCanonicalInitialAdmin
} from "rain-vats-0.2.32/src/concrete/authorize/OffchainAssetReceiptVaultAuthorizerV1.sol";

/// @title LibSaltConfig
/// @notice salt's bindings in rain-deploy's `ConfigRegistry`, all under the
/// root authority: the same account on every chain, so a consumer's creation
/// code is chain-invariant while each chain binds its own value.
library LibSaltConfig {
    /// @notice `abi.encode(address)`: the beacon salt tokens proxy.
    bytes32 internal constant VAULT_BEACON_NAME = keccak256("s01.salt.vault-beacon.v1");

    /// @notice `abi.encode(address)`: the beacon salt receipts proxy.
    bytes32 internal constant RECEIPT_BEACON_NAME = keccak256("s01.salt.receipt-beacon.v1");

    /// @notice `abi.encode(address,address)`: the (owner, authorizer) RBAC salt
    /// tokens initialize with.
    bytes32 internal constant RBAC_NAME = keccak256("s01.salt.rbac.v1");

    /// @notice `abi.encode(address)`: the initial owner every salt beacon is
    /// constructed with, read once in its constructor; ownership moves on-chain
    /// after.
    bytes32 internal constant BEACON_INITIAL_OWNER_NAME = keccak256("s01.salt.beacon-initial-owner.v1");

    /// @notice `abi.encode(address)`: the authoriser clone's initial admin,
    /// read once at its initialize.
    bytes32 internal constant AUTHORISER_INITIAL_ADMIN_NAME = keccak256("s01.salt.authoriser-initial-admin.v1");

    bytes32 internal constant SALT_DOMAIN = keccak256("s01.salt.0");

    /// @notice The bound beacon initial owner. Reverts `NameNotRegistered` where
    /// it is unbound.
    /// @return The beacon initial owner.
    function beaconInitialOwner() internal view returns (address) {
        // slither-disable-next-line unused-return
        (bytes memory value,) = LibConfigRegistry.resolve(
            LibRegistryAuthority.ROOT_AUTHORITY, BEACON_INITIAL_OWNER_NAME, keccak256("address")
        );
        return abi.decode(value, (address));
    }

    /// @notice The authoriser clone's initial admin, decoded as the clone's
    /// `initialize` decodes it. Reverts while unbound, and
    /// `NonCanonicalInitialAdmin` unless the value is one canonical address word.
    /// @return The authoriser initial admin.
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
