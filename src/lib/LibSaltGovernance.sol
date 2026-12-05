// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

/// @title LibSaltGovernance
/// @notice The accounts the salt config binds on Ethereum. Script-only: never in deployed bytecode.
library LibSaltGovernance {
    /// @notice The salt Safe, for minting not governing: the authoriser initial admin.
    address internal constant SALT_SAFE = 0x827e0C61917086c464b6844411636C377Fcc5dA3;
    /// @notice The S01 governance Safe: the initial governance (the beacon initial owner and the vaults' RBAC owner)
    /// and the root's approved delegate that executes the salt bundles.
    address internal constant GOVERNANCE_SAFE = 0x3840aeDaEc8e82f79d8F6a8F6ADCa271E13E0329;
}
