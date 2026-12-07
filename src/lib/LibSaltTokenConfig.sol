// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

/// @notice The deploy-time configuration for one SALT token.
/// @param name The receipt vault's ERC-20 `name()`.
/// @param symbol The receipt vault's ERC-20 `symbol()`.
struct TokenConfig {
    string name;
    string symbol;
}

/// @title LibSaltTokenConfig
/// @notice The canonical name/symbol table for the SALT tokens.
library LibSaltTokenConfig {
    /// @notice The SALT token deploy configs.
    /// @return The name/symbol table.
    function saltTokenConfigs() internal pure returns (TokenConfig[] memory) {
        TokenConfig[] memory configs = new TokenConfig[](1);
        configs[0] = TokenConfig({name: "Tokenized SALT Credit Notes", symbol: "tSALT"});
        return configs;
    }
}
