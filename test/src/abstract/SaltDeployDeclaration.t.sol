// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {RainDeployVerifyDeclaration} from "rain-deploy-0.1.54/src/abstract/RainDeployVerifyDeclaration.sol";
import {DeployDeclaration, RainDeploySuitesBase} from "rain-deploy-0.1.54/src/abstract/RainDeploySuitesBase.sol";

import {SaltDeploySuites} from "../../../src/abstract/SaltDeploySuites.sol";
import {SaltReceiptVault} from "../../../src/concrete/SaltReceiptVault.sol";
import {SaltReceipt} from "../../../src/concrete/SaltReceipt.sol";
import {SaltReceiptVaultBeacon} from "../../../src/concrete/SaltReceiptVaultBeacon.sol";
import {SaltReceiptBeacon} from "../../../src/concrete/SaltReceiptBeacon.sol";
import {
    SaltOffchainAssetReceiptVaultAuthorizerV1
} from "../../../src/concrete/authorize/SaltOffchainAssetReceiptVaultAuthorizerV1.sol";

/// @title SaltDeployDeclarationTest
/// @notice The suite fields only a dispatch, a verifier or a broadcast reads.
contract SaltDeployDeclarationTest is SaltDeploySuites, RainDeployVerifyDeclaration {
    function declaration()
        internal
        view
        override(SaltDeploySuites, RainDeploySuitesBase)
        returns (DeployDeclaration memory)
    {
        DeployDeclaration memory declared = super.declaration();
        declared.sourceCreationCode = sourceCreationCode;
        return declared;
    }

    function sourceCreationCode(string memory suite) internal pure returns (bytes memory) {
        bytes32 key = keccak256(bytes(suite));
        if (key == keccak256(bytes(RECEIPT_VAULT))) return type(SaltReceiptVault).creationCode;
        if (key == keccak256(bytes(RECEIPT))) return type(SaltReceipt).creationCode;
        if (key == keccak256(bytes(RECEIPT_VAULT_BEACON))) return type(SaltReceiptVaultBeacon).creationCode;
        if (key == keccak256(bytes(RECEIPT_BEACON))) return type(SaltReceiptBeacon).creationCode;
        if (key == keccak256(bytes(AUTHORIZER))) return type(SaltOffchainAssetReceiptVaultAuthorizerV1).creationCode;
        revert(string.concat("no source for suite: ", suite));
    }
}
