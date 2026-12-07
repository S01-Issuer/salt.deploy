// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {DeploySuite} from "rain-deploy-0.1.50/src/abstract/RainDeploySuitesBase.sol";
import {LibRainDeploy, SupportedNetwork} from "rain-deploy-0.1.50/src/lib/LibRainDeploy.sol";
import {Deploy} from "../../script/Deploy.sol";
import {LibSaltTokenConfig} from "../../src/lib/LibSaltTokenConfig.sol";

contract DeployPreDeployCheckHarness is Deploy {
    function suite(string memory name) external view returns (DeploySuite memory) {
        return suiteByName(declaration(), name);
    }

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
        return string.concat(TOKEN_PREFIX, lowercase(LibSaltTokenConfig.saltTokenConfigs()[0].symbol));
    }

    function uncheckedSuiteNames() external pure returns (string[] memory) {
        string[] memory names = new string[](3);
        names[0] = RECEIPT_VAULT;
        names[1] = RECEIPT;
        names[2] = AUTHORIZER;
        return names;
    }

    function deployNetworkConfigs() external view returns (SupportedNetwork[] memory) {
        return LibRainDeploy.declaredNetworkConfigs(declaration().deployNetworks);
    }

    function exposedPreDeployCheck(DeploySuite memory checked, SupportedNetwork memory network) external view {
        preDeployCheck(declaration(), checked, network);
    }
}
