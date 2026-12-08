// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {SaltReceipt} from "../../../src/concrete/SaltReceipt.sol";

contract SaltReceiptHarness is SaltReceipt {
    function vaultAssetSymbol() external pure returns (string memory) {
        return _vaultAssetSymbol();
    }
}
