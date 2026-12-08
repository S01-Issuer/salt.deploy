// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {LibSaltConfig} from "../../../src/lib/LibSaltConfig.sol";

/// @notice External calls, so `vm.expectRevert` sees `LibSaltConfig`'s reverts.
contract LibSaltConfigHarness {
    function beaconInitialOwner() external view returns (address) {
        return LibSaltConfig.beaconInitialOwner();
    }

    function authoriserInitialAdmin() external view returns (address) {
        return LibSaltConfig.authoriserInitialAdmin();
    }
}
