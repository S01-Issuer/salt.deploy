// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {SaltReceipt} from "../../../src/concrete/SaltReceipt.sol";

contract SaltReceiptHarness is SaltReceipt {
    function vaultAssetSymbol() external pure returns (string memory) {
        return _vaultAssetSymbol();
    }
}

contract SaltReceiptTest is Test {
    /// The vault's assets are off-chain SALT, so the receipt names SALT rather than asking the vault's `asset()`.
    function testVaultAssetSymbolIsSalt() external {
        assertEq(new SaltReceiptHarness().vaultAssetSymbol(), "SALT");
    }
}
