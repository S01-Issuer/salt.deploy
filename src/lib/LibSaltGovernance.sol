// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

/// @title LibSaltGovernance
/// @notice The salt Safe the salt bundles grant roles to. Script-only: never in deployed bytecode.
library LibSaltGovernance {
    /// @notice The salt Safe: holds DEPOSIT, WITHDRAW and CERTIFY on the authoriser clone.
    address internal constant SALT_SAFE = 0x827e0C61917086c464b6844411636C377Fcc5dA3;
}
