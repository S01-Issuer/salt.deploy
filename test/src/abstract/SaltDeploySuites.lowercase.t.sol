// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";

import {SaltDeploySuites} from "../../../src/abstract/SaltDeploySuites.sol";

contract SaltDeploySuitesLowercaseTest is SaltDeploySuites, Test {
    /// Every uppercase letter maps to its lowercase letter, including both ends of the range.
    function testLowercaseMapsEveryUppercaseLetter() external pure {
        assertEq(lowercase("ABCDEFGHIJKLMNOPQRSTUVWXYZ"), "abcdefghijklmnopqrstuvwxyz");
    }

    /// The bytes either side of the uppercase range, digits, hyphens and lowercase letters are unchanged.
    function testLowercaseLeavesEverythingElse() external pure {
        assertEq(lowercase("@[`{-09az"), "@[`{-09az");
    }

    /// The token suite key is the lowercased symbol.
    function testLowercaseOfTheTokenSymbol() external pure {
        assertEq(lowercase("tSALT"), "tsalt");
    }
}
