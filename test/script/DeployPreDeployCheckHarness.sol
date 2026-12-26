// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {DeploySuite} from "rain-deploy-0.1.62/src/abstract/RainDeploySuitesBase.sol";
import {LibRainDeploy, SupportedNetwork} from "rain-deploy-0.1.62/src/lib/LibRainDeploy.sol";
import {LibRainDeployDeclaration} from "rain-deploy-0.1.62/src/lib/LibRainDeployDeclaration.sol";
import {Deploy} from "../../script/Deploy.sol";
import {LibSaltTokenConfig} from "../../src/lib/LibSaltTokenConfig.sol";

contract DeployPreDeployCheckHarness is Deploy {
    function receiptVaultBeaconSuiteName() external pure returns (string memory) {
        return RECEIPT_VAULT_BEACON;
    }

    function receiptBeaconSuiteName() external pure returns (string memory) {
        return RECEIPT_BEACON;
    }

    function authoriserCloneSuiteName() external pure returns (string memory) {
        return AUTHORIZER_CLONE;
    }

    function tokenSuiteName() external pure returns (string memory) {
        return tokenSuite(LibSaltTokenConfig.saltTokenConfigs()[0]);
    }

    function uncheckedSuiteNames() external pure returns (string[] memory) {
        string[] memory names = new string[](3);
        names[0] = RECEIPT_VAULT;
        names[1] = RECEIPT;
        names[2] = AUTHORIZER;
        return names;
    }

    function taggedSuiteKeys(string memory name) external view returns (string[] memory) {
        DeploySuite[] memory released = declaration().released;
        bytes32 hashed = keccak256(bytes(name));
        uint256 count = 0;
        for (uint256 i = 0; i < released.length; i++) {
            if (keccak256(bytes(LibRainDeployDeclaration.suiteKeyName(released[i].suite))) == hashed) {
                count++;
            }
        }
        string[] memory tagged = new string[](count);
        count = 0;
        for (uint256 i = 0; i < released.length; i++) {
            if (keccak256(bytes(LibRainDeployDeclaration.suiteKeyName(released[i].suite))) == hashed) {
                tagged[count++] = released[i].suite;
            }
        }
        return tagged;
    }

    function deployNetworkConfigs() external view returns (SupportedNetwork[] memory) {
        return LibRainDeploy.declaredNetworkConfigs(declaration().deployNetworks);
    }

    function exposedPreDeployCheck(string memory key, SupportedNetwork memory network) external view {
        DeploySuite memory checked;
        checked.suite = key;
        preDeployCheck(declaration(), checked, network);
    }
}
