// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2026 S01 Issuer GmbH
pragma solidity ^0.8.25;

import {
    DeployCandidate,
    DeployDeclaration,
    DeployDependency,
    DeploySuite,
    RainDeploySuitesBase
} from "rain-deploy-0.1.47/src/abstract/RainDeploySuitesBase.sol";
import {ExternalDeployment} from "rain-deploy-0.1.47/src/abstract/RainDeployDeclarationChecks.sol";
import {LibRainDeploy} from "rain-deploy-0.1.47/src/lib/LibRainDeploy.sol";
import {LibRainDeployDeclaration} from "rain-deploy-0.1.47/src/lib/LibRainDeployDeclaration.sol";
import {LibRainDeployZoltuMechanism} from "rain-deploy-0.1.47/src/lib/LibRainDeployZoltuMechanism.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.47/src/lib/LibRegistryAuthority.sol";
import {CloneDeploy, LibRainDeployClone} from "rain-factory-0.2.24/src/lib/LibRainDeployClone.sol";
import {LibCloneCandidates} from "rain-factory-0.2.24/src/lib/LibCloneCandidates.sol";
import {LibRainDeployCloneMechanism} from "rain-factory-0.2.24/src/lib/LibRainDeployCloneMechanism.sol";
import {
    RegistryBeaconOnNetwork,
    RegistryBeaconProxyDeploy,
    RegistryBeaconProxyParams
} from "rain-factory-0.2.24/src/lib/LibRainDeployRegistryBeaconProxy.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_ADDRESS,
    RUNTIME_CODE as CLONE_FACTORY_RUNTIME_CODE,
    BYTECODE_HASH as CLONE_FACTORY_CODEHASH
} from "rain-factory-deploy-0.2.15/src/generated/0_1_15/CloneFactory.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_V8_ADDRESS,
    RUNTIME_CODE as CLONE_FACTORY_V8_RUNTIME_CODE,
    BYTECODE_HASH as CLONE_FACTORY_V8_CODEHASH
} from "rain-factory-deploy-0.2.15/src/generated/0_2_5/CloneFactory.sol";
import {
    DEPLOYED_ADDRESS as CONFIG_REGISTRY_ADDRESS,
    RUNTIME_CODE as CONFIG_REGISTRY_RUNTIME_CODE,
    BYTECODE_HASH as CONFIG_REGISTRY_CODEHASH
} from "rain-deploy-0.1.47/src/generated/0_1_29/ConfigRegistry.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V3_TAG,
    OffchainAssetReceiptVaultConfigV3
} from "rain-vats-0.2.27/src/interface/IOffchainAssetReceiptVaultV1.sol";
import {
    CREATION_CODE as SALT_RECEIPT_VAULT_CREATION_CODE,
    RUNTIME_CODE as SALT_RECEIPT_VAULT_RUNTIME_CODE
} from "../generated/candidate/SaltReceiptVault.sol";
import {
    CREATION_CODE as SALT_RECEIPT_CREATION_CODE,
    RUNTIME_CODE as SALT_RECEIPT_RUNTIME_CODE
} from "../generated/candidate/SaltReceipt.sol";
import {
    CREATION_CODE as SALT_RECEIPT_VAULT_BEACON_CREATION_CODE,
    RUNTIME_CODE as SALT_RECEIPT_VAULT_BEACON_RUNTIME_CODE
} from "../generated/candidate/SaltReceiptVaultBeacon.sol";
import {
    CREATION_CODE as SALT_RECEIPT_BEACON_CREATION_CODE,
    RUNTIME_CODE as SALT_RECEIPT_BEACON_RUNTIME_CODE
} from "../generated/candidate/SaltReceiptBeacon.sol";
import {
    CREATION_CODE as SALT_AUTHORIZER_CREATION_CODE,
    RUNTIME_CODE as SALT_AUTHORIZER_RUNTIME_CODE
} from "../generated/candidate/SaltOffchainAssetReceiptVaultAuthorizerV1.sol";
import {RUNTIME_CODE as SALT_TOKEN_PROXY_RUNTIME_CODE} from "../generated/SaltTokenProxy.sol";
import {LibSaltReceiptVaultDeploy} from "../lib/LibSaltReceiptVaultDeploy.sol";
import {LibSaltReceiptDeploy} from "../lib/LibSaltReceiptDeploy.sol";
import {LibSaltReceiptVaultBeaconDeploy} from "../lib/LibSaltReceiptVaultBeaconDeploy.sol";
import {LibSaltReceiptBeaconDeploy} from "../lib/LibSaltReceiptBeaconDeploy.sol";
import {LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy} from "../lib/LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.sol";
import {LibSaltAuthoriserClone, SALT_AUTHORISER_CLONE_SALT} from "../lib/LibSaltAuthoriserClone.sol";
import {LibSaltConfig} from "../lib/LibSaltConfig.sol";
import {LibReleasedSuites} from "../lib/LibReleasedSuites.sol";

/// @notice Suite keys are the `manual-sol-artifacts.yaml` dispatch choices.
abstract contract SaltDeploySuites is RainDeploySuitesBase {
    string constant RECEIPT_VAULT = "salt-receipt-vault";
    string constant RECEIPT = "salt-receipt";
    string constant RECEIPT_VAULT_BEACON = "salt-receipt-vault-beacon";
    string constant RECEIPT_BEACON = "salt-receipt-beacon";
    string constant AUTHORIZER = "salt-authorizer";
    string constant AUTHORIZER_CLONE = "salt-authorizer-clone";
    string constant TOKEN = "salt-token";

    string constant TOKEN_NAME = "SALT";
    string constant TOKEN_SYMBOL = "SALT";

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
        LibRainDeployZoltuMechanism.extend(declared);
        LibRainDeployCloneMechanism.extend(declared);
        LibRainDeployDeclaration.addReleased(declared, LibReleasedSuites.releasedSuites());
        LibRainDeployDeclaration.addCandidates(declared, zoltuCandidates());
        LibCloneCandidates.addClones(declared, authoriserClones());
        LibCloneCandidates.addRegistryBeaconProxies(declared, tokenSuites(declared));
        declared.externalDeployments = externalDeployments();
        return declared;
    }

    /// Dependencies no suite deploys.
    function externalDeployments() internal pure returns (ExternalDeployment[] memory) {
        ExternalDeployment[] memory externals = new ExternalDeployment[](3);
        externals[0] = ExternalDeployment({deployedAddress: CLONE_FACTORY_ADDRESS, codeHash: CLONE_FACTORY_CODEHASH});
        externals[1] =
            ExternalDeployment({deployedAddress: CLONE_FACTORY_V8_ADDRESS, codeHash: CLONE_FACTORY_V8_CODEHASH});
        externals[2] =
            ExternalDeployment({deployedAddress: CONFIG_REGISTRY_ADDRESS, codeHash: CONFIG_REGISTRY_CODEHASH});
        return externals;
    }

    function zoltuCandidates() internal pure returns (DeployCandidate[] memory) {
        DeployCandidate[] memory candidates = new DeployCandidate[](5);
        candidates[0] = receiptVaultCandidate();
        candidates[1] = receiptCandidate();
        candidates[2] = receiptVaultBeaconCandidate();
        candidates[3] = receiptBeaconCandidate();
        candidates[4] = authorizerCandidate();
        return candidates;
    }

    function receiptVaultCandidate() internal pure returns (DeployCandidate memory) {
        return zoltu(
            RECEIPT_VAULT,
            SALT_RECEIPT_VAULT_CREATION_CODE,
            LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS,
            LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_CODEHASH,
            SALT_RECEIPT_VAULT_RUNTIME_CODE,
            RECEIPT_VAULT_PATH,
            two(CONFIG_REGISTRY_ADDRESS, CONFIG_REGISTRY_RUNTIME_CODE, CLONE_FACTORY_V8_ADDRESS, CLONE_FACTORY_V8_RUNTIME_CODE)
        );
    }

    function receiptCandidate() internal pure returns (DeployCandidate memory) {
        return zoltu(
            RECEIPT,
            SALT_RECEIPT_CREATION_CODE,
            LibSaltReceiptDeploy.SALT_RECEIPT_DEPLOYED_ADDRESS,
            LibSaltReceiptDeploy.SALT_RECEIPT_DEPLOYED_CODEHASH,
            SALT_RECEIPT_RUNTIME_CODE,
            RECEIPT_PATH,
            new DeployDependency[](0)
        );
    }

    function receiptVaultBeaconCandidate() internal pure returns (DeployCandidate memory) {
        return zoltu(
            RECEIPT_VAULT_BEACON,
            SALT_RECEIPT_VAULT_BEACON_CREATION_CODE,
            LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS,
            LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_CODEHASH,
            SALT_RECEIPT_VAULT_BEACON_RUNTIME_CODE,
            RECEIPT_VAULT_BEACON_PATH,
            two(
                CONFIG_REGISTRY_ADDRESS,
                CONFIG_REGISTRY_RUNTIME_CODE,
                LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS,
                SALT_RECEIPT_VAULT_RUNTIME_CODE
            )
        );
    }

    function receiptBeaconCandidate() internal pure returns (DeployCandidate memory) {
        return zoltu(
            RECEIPT_BEACON,
            SALT_RECEIPT_BEACON_CREATION_CODE,
            LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_ADDRESS,
            LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_CODEHASH,
            SALT_RECEIPT_BEACON_RUNTIME_CODE,
            RECEIPT_BEACON_PATH,
            two(
                CONFIG_REGISTRY_ADDRESS,
                CONFIG_REGISTRY_RUNTIME_CODE,
                LibSaltReceiptDeploy.SALT_RECEIPT_DEPLOYED_ADDRESS,
                SALT_RECEIPT_RUNTIME_CODE
            )
        );
    }

    function authorizerCandidate() internal pure returns (DeployCandidate memory) {
        return zoltu(
            AUTHORIZER,
            SALT_AUTHORIZER_CREATION_CODE,
            LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.SALT_AUTHORIZER_DEPLOYED_ADDRESS,
            LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.SALT_AUTHORIZER_DEPLOYED_CODEHASH,
            SALT_AUTHORIZER_RUNTIME_CODE,
            AUTHORIZER_PATH,
            one(CONFIG_REGISTRY_ADDRESS, CONFIG_REGISTRY_RUNTIME_CODE)
        );
    }

    function authoriserClones() internal pure returns (CloneDeploy[] memory) {
        CloneDeploy[] memory clones = new CloneDeploy[](1);
        clones[0] = CloneDeploy({
            suite: AUTHORIZER_CLONE,
            factory: CLONE_FACTORY_ADDRESS,
            implementation: LibSaltAuthoriserClone.implementation(),
            data: LibSaltAuthoriserClone.cloneData(),
            initDataPerNetwork: false,
            initData: LibRainDeployClone.noInitDataPerNetwork,
            salt: SALT_AUTHORISER_CLONE_SALT,
            dependencies: two(
                CLONE_FACTORY_ADDRESS,
                CLONE_FACTORY_RUNTIME_CODE,
                LibSaltAuthoriserClone.implementation(),
                SALT_AUTHORIZER_RUNTIME_CODE
            )
        });
        return clones;
    }

    /// `abi.encode(OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V3_TAG, config)` for the SALT vault.
    function tokenData() internal pure returns (bytes memory) {
        return abi.encode(
            OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V3_TAG,
            OffchainAssetReceiptVaultConfigV3({
                name: TOKEN_NAME,
                symbol: TOKEN_SYMBOL,
                authority: LibRegistryAuthority.ROOT_AUTHORITY,
                rbacName: LibSaltConfig.RBAC_NAME,
                receiptBeaconName: LibSaltConfig.RECEIPT_BEACON_NAME,
                metadata: ""
            })
        );
    }

    /// The vault beacon is Zoltu-deployed, so it is at one address with one code hash on every network.
    /// @param chainIds The networks.
    /// @param proxyRuntimeCode The token proxy's runtime code.
    function tokenBeaconPerNetwork(uint256[] memory chainIds, bytes memory proxyRuntimeCode)
        internal
        pure
        returns (RegistryBeaconOnNetwork[] memory)
    {
        RegistryBeaconOnNetwork[] memory entries = new RegistryBeaconOnNetwork[](chainIds.length);
        for (uint256 i = 0; i < chainIds.length; i++) {
            entries[i] = RegistryBeaconOnNetwork({
                chainId: chainIds[i],
                beacon: LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS,
                codeHash: LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_CODEHASH,
                proxyCodeHash: keccak256(proxyRuntimeCode),
                proxyRuntimeCode: proxyRuntimeCode,
                implementation: LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS,
                implementationRuntimeCode: SALT_RECEIPT_VAULT_RUNTIME_CODE
            });
        }
        return entries;
    }

    /// @param chainIds The networks.
    /// @param proxyRuntimeCode The token proxy's runtime code.
    function tokenParams(uint256[] memory chainIds, bytes memory proxyRuntimeCode)
        internal
        pure
        returns (RegistryBeaconProxyParams memory)
    {
        return RegistryBeaconProxyParams({
            factory: CLONE_FACTORY_V8_ADDRESS,
            registry: CONFIG_REGISTRY_ADDRESS,
            authority: LibRegistryAuthority.ROOT_AUTHORITY,
            beaconName: LibSaltConfig.VAULT_BEACON_NAME,
            beaconPerNetwork: tokenBeaconPerNetwork(chainIds, proxyRuntimeCode),
            data: tokenData(),
            // The clone factory's effective salt already hashes `data`.
            salt: bytes32(0)
        });
    }

    function tokenSuites(DeployDeclaration memory declared)
        internal
        pure
        returns (RegistryBeaconProxyDeploy[] memory)
    {
        RegistryBeaconProxyParams memory params =
            tokenParams(LibCloneCandidates.chainIds(declared), SALT_TOKEN_PROXY_RUNTIME_CODE);
        RegistryBeaconProxyDeploy[] memory suites = new RegistryBeaconProxyDeploy[](1);
        suites[0] = RegistryBeaconProxyDeploy({
            suite: TOKEN,
            factory: params.factory,
            registry: params.registry,
            authority: params.authority,
            beaconName: params.beaconName,
            beaconPerNetwork: params.beaconPerNetwork,
            data: params.data,
            salt: params.salt,
            dependencies: three(
                CLONE_FACTORY_V8_ADDRESS,
                CLONE_FACTORY_V8_RUNTIME_CODE,
                CONFIG_REGISTRY_ADDRESS,
                CONFIG_REGISTRY_RUNTIME_CODE,
                LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS,
                SALT_RECEIPT_VAULT_RUNTIME_CODE
            ),
            runtimeCode: SALT_TOKEN_PROXY_RUNTIME_CODE
        });
        return suites;
    }

    function zoltu(
        string memory suite,
        bytes memory creationCode,
        address deployedAddress,
        bytes32 bytecodeHash,
        bytes memory runtimeCode,
        string memory artifactPath,
        DeployDependency[] memory dependencies
    ) internal pure returns (DeployCandidate memory) {
        return DeployCandidate({
            snapshot: DeploySuite({
                suite: suite,
                creationCode: creationCode,
                storedDeployedAddress: deployedAddress,
                storedBytecodeHash: bytecodeHash,
                storedRuntimeCode: runtimeCode,
                artifactPath: artifactPath,
                dependencies: dependencies,
                mechanismData: LibRainDeployZoltuMechanism.mechanismData(),
                networks: new string[](0),
                describedByMeta: ""
            }),
            unanchorableReason: ""
        });
    }

    function one(address a, bytes memory aCode) internal pure returns (DeployDependency[] memory) {
        DeployDependency[] memory dependencies = new DeployDependency[](1);
        dependencies[0] = DeployDependency({deployedAddress: a, runtimeCode: aCode});
        return dependencies;
    }

    function two(address a, bytes memory aCode, address b, bytes memory bCode)
        internal
        pure
        returns (DeployDependency[] memory)
    {
        DeployDependency[] memory dependencies = new DeployDependency[](2);
        dependencies[0] = DeployDependency({deployedAddress: a, runtimeCode: aCode});
        dependencies[1] = DeployDependency({deployedAddress: b, runtimeCode: bCode});
        return dependencies;
    }

    function three(address a, bytes memory aCode, address b, bytes memory bCode, address c, bytes memory cCode)
        internal
        pure
        returns (DeployDependency[] memory)
    {
        DeployDependency[] memory dependencies = new DeployDependency[](3);
        dependencies[0] = DeployDependency({deployedAddress: a, runtimeCode: aCode});
        dependencies[1] = DeployDependency({deployedAddress: b, runtimeCode: bCode});
        dependencies[2] = DeployDependency({deployedAddress: c, runtimeCode: cCode});
        return dependencies;
    }
}
