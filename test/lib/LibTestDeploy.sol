// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {Vm} from "forge-std-1.17.0/src/Vm.sol";
import {
    DEPLOYED_ADDRESS as CONFIG_REGISTRY_ADDRESS,
    RUNTIME_CODE as CONFIG_REGISTRY_RUNTIME_CODE
} from "rain-deploy-0.1.51/src/generated/0_1_29/ConfigRegistry.sol";
import {IConfigRegistryV5} from "rain-deploy-0.1.51/src/interface/IConfigRegistryV5.sol";

library LibTestDeploy {
    function etchConfigRegistry(Vm vm) internal {
        vm.etch(CONFIG_REGISTRY_ADDRESS, CONFIG_REGISTRY_RUNTIME_CODE);
    }

    /// The registry refuses a rebind at the moment of the binding it replaces.
    function bind(Vm vm, address authority, bytes32 name, string memory valueType, bytes memory value) internal {
        vm.warp(block.timestamp + 1);
        vm.prank(authority);
        IConfigRegistryV5(CONFIG_REGISTRY_ADDRESS).registerV5(authority, name, valueType, value, "");
    }
}
