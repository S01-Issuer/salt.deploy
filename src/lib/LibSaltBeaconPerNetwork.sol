// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {RegistryBeaconOnNetwork} from "rain-factory-0.2.30/src/lib/LibRainDeployRegistryBeaconProxy.sol";

/// @title LibSaltBeaconPerNetwork
/// @notice Builds a registry beacon proxy suite's `beaconPerNetwork`: the same beacon on every deployment network.
library LibSaltBeaconPerNetwork {
    /// @notice One entry per chain in `chainIds`, each the same beacon, implementation and proxy code.
    /// @param chainIds The networks.
    /// @param beacon The beacon.
    /// @param codeHash The beacon's code hash.
    /// @param implementation The implementation the beacon serves.
    /// @param proxyRuntimeCode The proxy's runtime code.
    /// @return The entries.
    function everywhere(
        uint256[] memory chainIds,
        address beacon,
        bytes32 codeHash,
        address implementation,
        bytes memory proxyRuntimeCode
    ) internal pure returns (RegistryBeaconOnNetwork[] memory) {
        RegistryBeaconOnNetwork[] memory entries = new RegistryBeaconOnNetwork[](chainIds.length);
        for (uint256 i = 0; i < chainIds.length; i++) {
            entries[i] = RegistryBeaconOnNetwork({
                chainId: chainIds[i],
                beacon: beacon,
                codeHash: codeHash,
                proxyCodeHash: keccak256(proxyRuntimeCode),
                proxyRuntimeCode: proxyRuntimeCode,
                implementation: implementation
            });
        }
        return entries;
    }
}
