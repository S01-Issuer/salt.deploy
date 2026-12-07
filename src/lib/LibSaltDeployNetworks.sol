// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {LibRainDeploy} from "rain-deploy-0.1.50/src/lib/LibRainDeploy.sol";

/// @title LibSaltDeployNetworks
/// @notice The SALT deploy network set: the one list of networks SALT deploys
/// to, as `rain-deploy`'s `LibRainDeploy` network names. Each name matches its
/// `[rpc_endpoints]` alias in `foundry.toml`.
library LibSaltDeployNetworks {
    /// @notice Ethereum mainnet: `LibRainDeploy.ETHEREUM`.
    string internal constant ETHEREUM = LibRainDeploy.ETHEREUM;

    /// @notice Every network SALT deploys to, as `foundry.toml` rpc aliases.
    /// @return The `foundry.toml` rpc aliases to deploy to.
    function deploymentNetworks() internal pure returns (string[] memory) {
        string[] memory networks = new string[](1);
        networks[0] = ETHEREUM;
        return networks;
    }
}
