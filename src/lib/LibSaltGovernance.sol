// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

/// @title LibSaltGovernance
/// @notice The accounts the salt config binds on Ethereum. Script-only: never in deployed bytecode.
library LibSaltGovernance {
    /// @notice The salt Safe: holds DEPOSIT, WITHDRAW and CERTIFY on the authoriser clone.
    address internal constant SALT_SAFE = 0x827e0C61917086c464b6844411636C377Fcc5dA3;
    /// @notice The S01 governance Safe: the beacon initial owner, the vaults' RBAC owner, the authoriser initial admin
    /// and the root's approved delegate that executes the salt bundles.
    address internal constant GOVERNANCE_SAFE = 0x3840aeDaEc8e82f79d8F6a8F6ADCa271E13E0329;
}
