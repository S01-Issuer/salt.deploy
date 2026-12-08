// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {BuildMigrations} from "../../script/BuildMigrations.sol";

contract BuildMigrationsWriterHarness is BuildMigrations {
    function writerAddress() external pure returns (address) {
        return writer();
    }
}
