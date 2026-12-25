// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {RainDeployVerifySnapshot} from "rain-deploy-0.1.62/src/abstract/RainDeployVerifySnapshot.sol";
import {DEPLOYED_ADDRESS as CONFIG_REGISTRY_ADDRESS} from "rain-deploy-0.1.62/src/generated/0_1_29/ConfigRegistry.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.62/src/lib/LibRegistryAuthority.sol";
import {SaltDeploySuites} from "src/abstract/SaltDeploySuites.sol";
import {LibSaltConfig} from "src/lib/LibSaltConfig.sol";
import {LibSaltReceiptBeaconDeploy} from "src/generated/LibSaltReceiptBeaconDeploy.sol";
import {DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS} from "src/generated/candidate/SaltAuthorizerClone.sol";
import {LibTestDeploy} from "test/lib/LibTestDeploy.sol";

contract SaltDeploySnapshotTest is SaltDeploySuites, RainDeployVerifySnapshot {
    /// Values other than the build's check the snapshot does not depend on
    /// them; only a suite's declared dependency etches the registry back.
    function setUp() public {
        LibTestDeploy.etchConfigRegistry(vm);
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.BEACON_INITIAL_OWNER_NAME,
            "address",
            abi.encode(address(0xBEAC0))
        );
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME,
            "address",
            abi.encode(address(0xAD31))
        );
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.RBAC_NAME,
            "(address,address)",
            abi.encode(address(0x0A1), SALT_AUTHORIZER_CLONE_ADDRESS)
        );
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.RECEIPT_BEACON_NAME,
            "address",
            abi.encode(LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_ADDRESS)
        );
        vm.etch(CONFIG_REGISTRY_ADDRESS, hex"");
    }
}
