// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {RainDeployBroadcast} from "rain-deploy-0.1.53/src/abstract/RainDeployBroadcast.sol";
import {DeployDeclaration, DeploySuite} from "rain-deploy-0.1.53/src/abstract/RainDeploySuitesBase.sol";
import {SupportedNetwork} from "rain-deploy-0.1.53/src/lib/LibRainDeploy.sol";
import {LibConfigRegistry} from "rain-deploy-0.1.53/src/lib/LibConfigRegistry.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.53/src/lib/LibRegistryAuthority.sol";
import {
    LibOffchainAssetReceiptVaultRbac,
    OffchainAssetReceiptVaultRbacV1,
    OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE_HASH
} from "rain-vats-0.2.32/src/lib/LibOffchainAssetReceiptVaultRbac.sol";
import {LibSafeInvariants} from "s01-governance-0.1.1/src/lib/LibSafeInvariants.sol";
import {SaltDeploySuites} from "../src/abstract/SaltDeploySuites.sol";
import {LibSaltAuthoriserClone} from "../src/lib/LibSaltAuthoriserClone.sol";
import {LibSaltConfig} from "../src/lib/LibSaltConfig.sol";
import {LibSaltReceiptBeaconDeploy} from "../src/lib/LibSaltReceiptBeaconDeploy.sol";
import {LibSaltReceiptVaultBeaconDeploy} from "../src/lib/LibSaltReceiptVaultBeaconDeploy.sol";
import {LibSaltTokenConfig, TokenConfig} from "../src/lib/LibSaltTokenConfig.sol";

error BeaconInitialOwnerMismatch(address bound, address expected);
error AuthoriserInitialAdminMismatch(address bound, address expected);
error VaultBeaconMismatch(address bound, address expected);
error ReceiptBeaconMismatch(address bound, address expected);
error RbacOwnerMismatch(address bound, address expected);
error RbacAuthorizerMismatch(address bound, address expected);

/// @title Deploy
/// @notice `RainDeployBroadcast` over `SaltDeploySuites`. Before each network it
/// refuses unless every registry binding the suite's construction or
/// initialisation resolves is bound to this repo's pin (an unbound name reverts
/// in the registry).
contract Deploy is SaltDeploySuites, RainDeployBroadcast {
    function preDeployCheck(DeployDeclaration memory, DeploySuite memory suite, SupportedNetwork memory network)
        internal
        view
        override
    {
        address governanceSafe = LibSafeInvariants.safeForChainId(network.chainId);
        bytes32 name = keccak256(bytes(suite.suite));
        if (name == keccak256(bytes(RECEIPT_VAULT_BEACON)) || name == keccak256(bytes(RECEIPT_BEACON))) {
            address bound = LibSaltConfig.beaconInitialOwner();
            if (bound != governanceSafe) {
                revert BeaconInitialOwnerMismatch(bound, governanceSafe);
            }
        } else if (name == keccak256(bytes(AUTHORIZER_CLONE))) {
            address bound = LibSaltConfig.authoriserInitialAdmin();
            if (bound != governanceSafe) {
                revert AuthoriserInitialAdminMismatch(bound, governanceSafe);
            }
        } else if (isTokenSuite(name)) {
            checkToken(governanceSafe);
        }
    }

    function isTokenSuite(bytes32 name) internal pure returns (bool) {
        TokenConfig[] memory configs = LibSaltTokenConfig.saltTokenConfigs();
        for (uint256 i = 0; i < configs.length; i++) {
            if (name == keccak256(bytes(tokenSuite(configs[i])))) {
                return true;
            }
        }
        return false;
    }

    function checkToken(address governanceSafe) internal view {
        address vaultBeacon = boundAddress(LibSaltConfig.VAULT_BEACON_NAME);
        if (vaultBeacon != LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS) {
            revert VaultBeaconMismatch(
                vaultBeacon, LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS
            );
        }
        address receiptBeacon = boundAddress(LibSaltConfig.RECEIPT_BEACON_NAME);
        if (receiptBeacon != LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_ADDRESS) {
            revert ReceiptBeaconMismatch(receiptBeacon, LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_ADDRESS);
        }
        // slither-disable-next-line unused-return
        (bytes memory value,) = LibConfigRegistry.resolve(
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.RBAC_NAME,
            OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE_HASH
        );
        OffchainAssetReceiptVaultRbacV1 memory rbac = LibOffchainAssetReceiptVaultRbac.decodeCanonical(
            LibRegistryAuthority.ROOT_AUTHORITY, LibSaltConfig.RBAC_NAME, value
        );
        if (rbac.owner != governanceSafe) {
            revert RbacOwnerMismatch(rbac.owner, governanceSafe);
        }
        address expectedAuthorizer = LibSaltAuthoriserClone.cloneDeployedAddress();
        if (address(rbac.authorizer) != expectedAuthorizer) {
            revert RbacAuthorizerMismatch(address(rbac.authorizer), expectedAuthorizer);
        }
    }

    function boundAddress(bytes32 name) internal view returns (address) {
        // slither-disable-next-line unused-return
        (bytes memory value,) =
            LibConfigRegistry.resolve(LibRegistryAuthority.ROOT_AUTHORITY, name, keccak256("address"));
        return abi.decode(value, (address));
    }
}
