// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Receipt} from "rain-vats-0.2.30/src/concrete/receipt/Receipt.sol";

string constant VAULT_ASSET_SYMBOL = "SALT";

contract SaltReceipt is Receipt {
    function _vaultAssetSymbol() internal pure override returns (string memory) {
        return VAULT_ASSET_SYMBOL;
    }
}
