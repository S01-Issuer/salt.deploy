// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {DeployDeclaration, RainDeploySuitesBase} from "rain-deploy-0.1.62/src/abstract/RainDeploySuitesBase.sol";
import {ExternalDeployment} from "rain-deploy-0.1.62/src/abstract/RainDeployDeclarationChecks.sol";
import {LibRainDeployDeclaration} from "rain-deploy-0.1.62/src/lib/LibRainDeployDeclaration.sol";
import {LazyBytes, LazyKeyOutOfRange} from "rain-deploy-0.1.62/src/lib/LibLazyBytes.sol";
import {LibRainDeployZoltuMechanism} from "rain-deploy-0.1.62/src/lib/LibRainDeployZoltuMechanism.sol";
import {LibRainDeployCloneMechanism} from "rain-factory-0.2.40/src/lib/LibRainDeployCloneMechanism.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_ADDRESS,
    BYTECODE_HASH as CLONE_FACTORY_CODEHASH,
    RUNTIME_CODE as CLONE_FACTORY_RUNTIME_CODE
} from "rain-factory-deploy-0.2.29/src/generated/0_2_5/CloneFactory.sol";
import {
    DEPLOYED_ADDRESS as CONFIG_REGISTRY_ADDRESS,
    BYTECODE_HASH as CONFIG_REGISTRY_CODEHASH,
    RUNTIME_CODE as CONFIG_REGISTRY_RUNTIME_CODE
} from "rain-deploy-0.1.62/src/generated/0_1_29/ConfigRegistry.sol";
import {LibSaltDeployNetworks} from "../lib/LibSaltDeployNetworks.sol";
import {TokenConfig} from "../lib/LibSaltTokenConfig.sol";
import {LibReleasedSuites} from "../generated/LibReleasedSuites.sol";

/// @title SaltDeploySuites
/// @notice Every deterministic deployment this repo makes, declared once for
/// the deploy script and the verification tests: the frozen
/// `src/generated/<tag>/` releases only.
///
/// Suite keys are the `manual-sol-artifacts.yaml` dispatch choices.
abstract contract SaltDeploySuites is RainDeploySuitesBase {
    string constant RECEIPT_VAULT = "salt-receipt-vault";
    string constant RECEIPT = "salt-receipt";
    string constant RECEIPT_VAULT_BEACON = "salt-receipt-vault-beacon";
    string constant RECEIPT_BEACON = "salt-receipt-beacon";
    string constant AUTHORIZER = "salt-offchain-asset-receipt-vault-authorizer";
    string constant AUTHORIZER_CLONE = "salt-authoriser";
    string constant TOKEN_PREFIX = "salt-token-";

    string constant RECEIPT_VAULT_PATH = "src/concrete/SaltReceiptVault.sol:SaltReceiptVault";
    string constant RECEIPT_PATH = "src/concrete/SaltReceipt.sol:SaltReceipt";
    string constant RECEIPT_VAULT_BEACON_PATH = "src/concrete/SaltReceiptVaultBeacon.sol:SaltReceiptVaultBeacon";
    string constant RECEIPT_BEACON_PATH = "src/concrete/SaltReceiptBeacon.sol:SaltReceiptBeacon";
    string constant AUTHORIZER_PATH =
        "src/concrete/authorize/SaltOffchainAssetReceiptVaultAuthorizerV1.sol:SaltOffchainAssetReceiptVaultAuthorizerV1";

    /// @inheritdoc RainDeploySuitesBase
    function declaration() internal view virtual override returns (DeployDeclaration memory) {
        DeployDeclaration memory declared;
        LibRainDeployDeclaration.extend(declared);
        LibRainDeployDeclaration.setNetworks(declared, LibSaltDeployNetworks.deploymentNetworks());
        LibRainDeployZoltuMechanism.extend(declared);
        LibRainDeployCloneMechanism.extend(declared);
        LibRainDeployDeclaration.addReleased(
            declared, LibReleasedSuites.releasedSuites(LibRainDeployDeclaration.everyNetwork(declared))
        );
        declared.externalDeployments = externalDeployments();
        return declared;
    }

    /// Dependencies no suite deploys.
    function externalDeployments() internal pure returns (ExternalDeployment[] memory) {
        ExternalDeployment[] memory externals = new ExternalDeployment[](2);
        externals[0] = ExternalDeployment({
            deployedAddress: CLONE_FACTORY_ADDRESS,
            codeHash: CLONE_FACTORY_CODEHASH,
            runtimeCode: LazyBytes(externalRuntimeCode, 0)
        });
        externals[1] = ExternalDeployment({
            deployedAddress: CONFIG_REGISTRY_ADDRESS,
            codeHash: CONFIG_REGISTRY_CODEHASH,
            runtimeCode: LazyBytes(externalRuntimeCode, 1)
        });
        return externals;
    }

    /// @param i The index into `externalDeployments`.
    function externalRuntimeCode(uint256 i) internal pure returns (bytes memory) {
        if (i == 0) return CLONE_FACTORY_RUNTIME_CODE;
        if (i == 1) return CONFIG_REGISTRY_RUNTIME_CODE;
        revert LazyKeyOutOfRange(i);
    }

    /// Suite keys allow only lowercase letters and hyphens; token symbols carry uppercase.
    function lowercase(string memory s) internal pure returns (string memory) {
        bytes memory b = bytes(s);
        bytes memory out = new bytes(b.length);
        for (uint256 i = 0; i < b.length; i++) {
            bytes1 c = b[i];
            out[i] = c >= "A" && c <= "Z" ? bytes1(uint8(c) + 32) : c;
        }
        return string(out);
    }

    function tokenSuite(TokenConfig memory config) internal pure returns (string memory) {
        return string.concat(TOKEN_PREFIX, lowercase(config.symbol));
    }
}
