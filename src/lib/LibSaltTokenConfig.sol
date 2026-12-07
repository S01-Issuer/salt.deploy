// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

/// @param name The receipt vault's ERC-20 `name()`.
/// @param symbol The receipt vault's ERC-20 `symbol()`.
struct TokenConfig {
    string name;
    string symbol;
}

library LibSaltTokenConfig {
    function saltTokenConfig() internal pure returns (TokenConfig memory) {
        return TokenConfig({name: "Tokenized SALT Credit Notes", symbol: "tSALT"});
    }
}
