// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {
    DeployCandidate,
    DeployDeclaration,
    DeployDependency,
    DeploySuite,
    RainDeploySuitesBase
} from "rain-deploy-0.1.50/src/abstract/RainDeploySuitesBase.sol";
import {ExternalDeployment} from "rain-deploy-0.1.50/src/abstract/RainDeployDeclarationChecks.sol";
import {LibRainDeployDeclaration} from "rain-deploy-0.1.50/src/lib/LibRainDeployDeclaration.sol";
import {LibRainDeployZoltuMechanism} from "rain-deploy-0.1.50/src/lib/LibRainDeployZoltuMechanism.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.50/src/lib/LibRegistryAuthority.sol";
import {CloneDeploy, LibRainDeployClone} from "rain-factory-0.2.28/src/lib/LibRainDeployClone.sol";
import {LibCloneCandidates} from "rain-factory-0.2.28/src/lib/LibCloneCandidates.sol";
import {LibRainDeployCloneMechanism} from "rain-factory-0.2.28/src/lib/LibRainDeployCloneMechanism.sol";
import {
    RegistryBeaconOnNetwork,
    RegistryBeaconProxyDeploy,
    RegistryBeaconProxyParams
} from "rain-factory-0.2.28/src/lib/LibRainDeployRegistryBeaconProxy.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_ADDRESS,
    RUNTIME_CODE as CLONE_FACTORY_RUNTIME_CODE,
    BYTECODE_HASH as CLONE_FACTORY_CODEHASH
} from "rain-factory-deploy-0.2.18/src/generated/candidate/CloneFactory.sol";
import {
    DEPLOYED_ADDRESS as CONFIG_REGISTRY_ADDRESS,
    RUNTIME_CODE as CONFIG_REGISTRY_RUNTIME_CODE,
    BYTECODE_HASH as CONFIG_REGISTRY_CODEHASH
} from "rain-deploy-0.1.50/src/generated/0_1_29/ConfigRegistry.sol";
import {
    OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V4_TAG,
    OffchainAssetReceiptVaultConfigV4
} from "rain-vats-0.2.31/src/interface/IOffchainAssetReceiptVaultV2.sol";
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
import {
    DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS,
    RUNTIME_CODE as SALT_AUTHORIZER_CLONE_RUNTIME_CODE
} from "../generated/candidate/SaltAuthorizerClone.sol";
import {RUNTIME_CODE as SALT_TOKEN_PROXY_RUNTIME_CODE} from "../generated/SaltTokenProxy.sol";
import {LibSaltReceiptVaultDeploy} from "../lib/LibSaltReceiptVaultDeploy.sol";
import {LibSaltReceiptDeploy} from "../lib/LibSaltReceiptDeploy.sol";
import {LibSaltReceiptVaultBeaconDeploy} from "../lib/LibSaltReceiptVaultBeaconDeploy.sol";
import {LibSaltReceiptBeaconDeploy} from "../lib/LibSaltReceiptBeaconDeploy.sol";
import {
    LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy
} from "../lib/LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.sol";
import {LibSaltAuthoriserClone, SALT_AUTHORISER_CLONE_SALT} from "../lib/LibSaltAuthoriserClone.sol";
import {LibSaltConfig} from "../lib/LibSaltConfig.sol";
import {LibSaltDeployNetworks} from "../lib/LibSaltDeployNetworks.sol";
import {LibSaltTokenConfig, TokenConfig} from "../lib/LibSaltTokenConfig.sol";
import {LibReleasedSuites} from "../lib/LibReleasedSuites.sol";

/// @title SaltDeploySuites
/// @notice Every deterministic deployment this repo makes, declared once for
/// the deploy script and the verification tests. Released suites alias the
/// frozen `src/generated/<tag>/` record; candidates alias `candidate/`.
///
/// Suite keys are the `manual-sol-artifacts.yaml` dispatch choices.
abstract contract SaltDeploySuites is RainDeploySuitesBase {
    string constant RECEIPT_VAULT = "salt-receipt-vault";
    string constant RECEIPT = "salt-receipt";
    string constant RECEIPT_VAULT_BEACON = "salt-receipt-vault-beacon";
    string constant RECEIPT_BEACON = "salt-receipt-beacon";
    string constant AUTHORIZER = "salt-offchain-asset-receipt-vault-authorizer";
    string constant AUTHORISER = "salt-authoriser";
    string constant TOKEN = "salt-token";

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
        LibRainDeployDeclaration.addReleased(declared, LibReleasedSuites.releasedSuites());
        LibRainDeployDeclaration.addCandidates(declared, zoltuCandidates());
        LibCloneCandidates.addClones(declared, authoriserClones());
        addTokenSuites(declared, LibSaltTokenConfig.saltTokenConfigs());
        declared.externalDeployments = externalDeployments();
        return declared;
    }

    /// Dependencies no suite deploys.
    function externalDeployments() internal pure returns (ExternalDeployment[] memory) {
        ExternalDeployment[] memory externals = new ExternalDeployment[](2);
        externals[0] = ExternalDeployment({deployedAddress: CLONE_FACTORY_ADDRESS, codeHash: CLONE_FACTORY_CODEHASH});
        externals[1] =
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
        return anchored(
            zoltu(
                RECEIPT_VAULT,
                SALT_RECEIPT_VAULT_CREATION_CODE,
                LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS,
                LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_CODEHASH,
                SALT_RECEIPT_VAULT_RUNTIME_CODE,
                RECEIPT_VAULT_PATH,
                two(
                    CONFIG_REGISTRY_ADDRESS,
                    CONFIG_REGISTRY_RUNTIME_CODE,
                    CLONE_FACTORY_ADDRESS,
                    CLONE_FACTORY_RUNTIME_CODE
                )
            )
        );
    }

    function receiptCandidate() internal pure returns (DeployCandidate memory) {
        return anchored(
            zoltu(
                RECEIPT,
                SALT_RECEIPT_CREATION_CODE,
                LibSaltReceiptDeploy.SALT_RECEIPT_DEPLOYED_ADDRESS,
                LibSaltReceiptDeploy.SALT_RECEIPT_DEPLOYED_CODEHASH,
                SALT_RECEIPT_RUNTIME_CODE,
                RECEIPT_PATH,
                new DeployDependency[](0)
            )
        );
    }

    function receiptVaultBeaconCandidate() internal pure returns (DeployCandidate memory) {
        return anchored(
            zoltu(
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
            )
        );
    }

    function receiptBeaconCandidate() internal pure returns (DeployCandidate memory) {
        return anchored(
            zoltu(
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
            )
        );
    }

    function authorizerCandidate() internal pure returns (DeployCandidate memory) {
        return anchored(
            zoltu(
                AUTHORIZER,
                SALT_AUTHORIZER_CREATION_CODE,
                LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.SALT_AUTHORIZER_DEPLOYED_ADDRESS,
                LibSaltOffchainAssetReceiptVaultAuthorizerV1Deploy.SALT_AUTHORIZER_DEPLOYED_CODEHASH,
                SALT_AUTHORIZER_RUNTIME_CODE,
                AUTHORIZER_PATH,
                one(CONFIG_REGISTRY_ADDRESS, CONFIG_REGISTRY_RUNTIME_CODE)
            )
        );
    }

    function authoriserClones() internal pure returns (CloneDeploy[] memory) {
        CloneDeploy[] memory clones = new CloneDeploy[](1);
        clones[0] = CloneDeploy({
            suite: AUTHORISER,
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

    /// `abi.encode(OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V4_TAG, config)` for the SALT vault.
    /// @param tokenConfig The token's name and symbol.
    function tokenData(TokenConfig memory tokenConfig) internal pure returns (bytes memory) {
        return abi.encode(
            OFFCHAIN_ASSET_RECEIPT_VAULT_CONFIG_V4_TAG,
            OffchainAssetReceiptVaultConfigV4({
                name: tokenConfig.name,
                symbol: tokenConfig.symbol,
                authority: LibRegistryAuthority.ROOT_AUTHORITY,
                rbacName: LibSaltConfig.RBAC_NAME,
                receiptBeaconName: LibSaltConfig.RECEIPT_BEACON_NAME,
                metadata: "",
                domainConfig: abi.encode(LibSaltConfig.SALT_DOMAIN)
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
                implementation: LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS
            });
        }
        return entries;
    }

    /// @param tokenConfig The token's name and symbol.
    /// @param chainIds The networks.
    /// @param proxyRuntimeCode The token proxy's runtime code.
    function tokenParams(TokenConfig memory tokenConfig, uint256[] memory chainIds, bytes memory proxyRuntimeCode)
        internal
        pure
        returns (RegistryBeaconProxyParams memory)
    {
        return RegistryBeaconProxyParams({
            factory: CLONE_FACTORY_ADDRESS,
            registry: CONFIG_REGISTRY_ADDRESS,
            authority: LibRegistryAuthority.ROOT_AUTHORITY,
            beaconName: LibSaltConfig.VAULT_BEACON_NAME,
            beaconPerNetwork: tokenBeaconPerNetwork(chainIds, proxyRuntimeCode),
            data: tokenData(tokenConfig),
            // The clone factory's effective salt already hashes `data`.
            salt: bytes32(0)
        });
    }

    function addTokenSuites(DeployDeclaration memory declared, TokenConfig[] memory configs) internal pure {
        LibCloneCandidates.addRegistryBeaconProxies(
            declared, tokenSuites(LibCloneCandidates.chainIds(declared), configs)
        );
    }

    function tokenSuites(uint256[] memory chainIds, TokenConfig[] memory configs)
        internal
        pure
        returns (RegistryBeaconProxyDeploy[] memory)
    {
        RegistryBeaconProxyDeploy[] memory suites = new RegistryBeaconProxyDeploy[](configs.length);
        for (uint256 i = 0; i < configs.length; i++) {
            RegistryBeaconProxyParams memory params = tokenParams(configs[i], chainIds, SALT_TOKEN_PROXY_RUNTIME_CODE);
            suites[i] = RegistryBeaconProxyDeploy({
                suite: TOKEN,
                factory: params.factory,
                registry: params.registry,
                authority: params.authority,
                beaconName: params.beaconName,
                beaconPerNetwork: params.beaconPerNetwork,
                data: params.data,
                salt: params.salt,
                dependencies: tokenDependencies(),
                runtimeCode: SALT_TOKEN_PROXY_RUNTIME_CODE
            });
        }
        return suites;
    }

    /// What the token's `initialize` calls: the factory and registry, the receipt beacon it binds the receipt to, the
    /// authoriser clone the RBAC binding names, the vault beacon it binds, and the vault implementation that beacon
    /// points at.
    function tokenDependencies() internal pure returns (DeployDependency[] memory) {
        DeployDependency[] memory dependencies = new DeployDependency[](6);
        dependencies[0] =
            DeployDependency({deployedAddress: CLONE_FACTORY_ADDRESS, runtimeCode: CLONE_FACTORY_RUNTIME_CODE});
        dependencies[1] =
            DeployDependency({deployedAddress: CONFIG_REGISTRY_ADDRESS, runtimeCode: CONFIG_REGISTRY_RUNTIME_CODE});
        dependencies[2] = DeployDependency({
            deployedAddress: LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_ADDRESS,
            runtimeCode: SALT_RECEIPT_BEACON_RUNTIME_CODE
        });
        dependencies[3] = DeployDependency({
            deployedAddress: SALT_AUTHORIZER_CLONE_ADDRESS, runtimeCode: SALT_AUTHORIZER_CLONE_RUNTIME_CODE
        });
        dependencies[4] = DeployDependency({
            deployedAddress: LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS,
            runtimeCode: SALT_RECEIPT_VAULT_RUNTIME_CODE
        });
        dependencies[5] = DeployDependency({
            deployedAddress: LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS,
            runtimeCode: SALT_RECEIPT_VAULT_BEACON_RUNTIME_CODE
        });
        return dependencies;
    }

    function zoltu(
        string memory suite,
        bytes memory creationCode,
        address deployedAddress,
        bytes32 bytecodeHash,
        bytes memory runtimeCode,
        string memory artifactPath,
        DeployDependency[] memory dependencies
    ) internal pure returns (DeploySuite memory) {
        return DeploySuite({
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
        });
    }

    function anchored(DeploySuite memory snapshot) internal pure returns (DeployCandidate memory) {
        return DeployCandidate({snapshot: snapshot, unanchorableReason: ""});
    }

    function unanchored(DeploySuite memory snapshot, string memory reason)
        internal
        pure
        returns (DeployCandidate memory)
    {
        return DeployCandidate({snapshot: snapshot, unanchorableReason: reason});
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
}
