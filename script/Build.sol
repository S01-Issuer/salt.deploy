// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Vm} from "forge-std-1.17.0/src/Vm.sol";
import {RAIN_COPYRIGHT_TEXT, RAIN_SPDX_LICENSE_IDENTIFIER} from "rain-sol-codegen-0.1.39/src/lib/LibCodeGen.sol";
import {BuildScript, GeneratedContract} from "rain-deploy-0.1.62/src/abstract/BuildScript.sol";
import {DeployDeclaration, DeploySuite, SnapshotFile} from "rain-deploy-0.1.62/src/abstract/RainDeploySuitesBase.sol";
import {DeployDependency, LibRainDeploy} from "rain-deploy-0.1.62/src/lib/LibRainDeploy.sol";
import {LibLazyBytes} from "rain-deploy-0.1.62/src/lib/LibLazyBytes.sol";
import {LibRainDeployDeclaration} from "rain-deploy-0.1.62/src/lib/LibRainDeployDeclaration.sol";
import {LibRainDeploySnapshot} from "rain-deploy-0.1.62/src/lib/LibRainDeploySnapshot.sol";
import {LibRainDeployZoltuMechanism} from "rain-deploy-0.1.62/src/lib/LibRainDeployZoltuMechanism.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.62/src/lib/LibRegistryAuthority.sol";
import {IConfigRegistryV5} from "rain-deploy-0.1.62/src/interface/IConfigRegistryV5.sol";
import {
    DEPLOYED_ADDRESS as CONFIG_REGISTRY_ADDRESS,
    BYTECODE_HASH as CONFIG_REGISTRY_CODEHASH,
    RUNTIME_CODE as CONFIG_REGISTRY_RUNTIME_CODE
} from "rain-deploy-0.1.62/src/generated/0_1_29/ConfigRegistry.sol";
import {
    DEPLOYED_ADDRESS as CLONE_FACTORY_ADDRESS,
    BYTECODE_HASH as CLONE_FACTORY_CODEHASH
} from "rain-factory-deploy-0.2.29/src/generated/0_2_5/CloneFactory.sol";
import {
    CLONE_UNANCHORABLE_REASON,
    CloneDeploy,
    LibRainDeployClone
} from "rain-factory-0.2.40/src/lib/LibRainDeployClone.sol";
import {LibRainDeployCloneBuild} from "rain-factory-0.2.40/src/lib/LibRainDeployCloneBuild.sol";
import {LibRainDeployCloneMechanism} from "rain-factory-0.2.40/src/lib/LibRainDeployCloneMechanism.sol";
import {
    LibRainDeployRegistryBeaconProxy,
    REGISTRY_BEACON_PROXY_UNANCHORABLE_REASON,
    RegistryBeaconProxyDeploy,
    RegistryBeaconProxyParams
} from "rain-factory-0.2.40/src/lib/LibRainDeployRegistryBeaconProxy.sol";
import {SaltDeploySuites} from "../src/abstract/SaltDeploySuites.sol";
import {LibSaltAuthoriserClone, SALT_AUTHORISER_CLONE_SALT} from "../src/lib/LibSaltAuthoriserClone.sol";
import {LibSaltConfig} from "../src/lib/LibSaltConfig.sol";
import {LibSaltReceiptVaultDeploy} from "../src/generated/LibSaltReceiptVaultDeploy.sol";
import {
    DEPLOYED_ADDRESS as SALT_RECEIPT_VAULT_0_1_5,
    BYTECODE_HASH as SALT_RECEIPT_VAULT_CODEHASH_0_1_5
} from "../src/generated/0_1_5/SaltReceiptVault.sol";
import {
    DEPLOYED_ADDRESS as SALT_RECEIPT_0_1_5,
    BYTECODE_HASH as SALT_RECEIPT_CODEHASH_0_1_5
} from "../src/generated/0_1_5/SaltReceipt.sol";
import {LibSaltTokenConfig, TokenConfig} from "../src/lib/LibSaltTokenConfig.sol";
import {LibSaltTokenParams} from "../src/lib/LibSaltTokenParams.sol";
import {LibSaltTokenProxy} from "../src/generated/LibSaltTokenProxy.sol";

string constant SALT_TOKEN_PROXY_PATH = "src/generated/LibSaltTokenProxy.sol";

/// Thrown when an unanchorable generated contract has no factory suite.
/// @param suite Its suite key.
error NoFactorySuite(string suite);

/// Thrown when a beacon wraps an implementation no release holds.
/// @param implementation The implementation's address.
error BeaconImplementationNotReleased(address implementation);

contract Build is BuildScript, SaltDeploySuites {
    /// @inheritdoc BuildScript
    function generatedContracts(DeployDeclaration memory d)
        internal
        view
        override
        returns (GeneratedContract[] memory)
    {
        DeploySuite[] memory factory = factorySuites(d);
        GeneratedContract[] memory contracts = new GeneratedContract[](7);
        contracts[0] = zoltuContract(
            "SaltReceiptVault",
            "SALT_RECEIPT_VAULT",
            RECEIPT_VAULT,
            RECEIPT_VAULT_PATH,
            two(CONFIG_REGISTRY_ADDRESS, CONFIG_REGISTRY_CODEHASH, CLONE_FACTORY_ADDRESS, CLONE_FACTORY_CODEHASH),
            d.networks
        );
        contracts[1] =
            zoltuContract("SaltReceipt", "SALT_RECEIPT", RECEIPT, RECEIPT_PATH, new DeployDependency[](0), d.networks);
        contracts[2] = zoltuContract(
            "SaltReceiptVaultBeacon",
            "SALT_RECEIPT_VAULT_BEACON",
            RECEIPT_VAULT_BEACON,
            RECEIPT_VAULT_BEACON_PATH,
            two(
                CONFIG_REGISTRY_ADDRESS,
                CONFIG_REGISTRY_CODEHASH,
                SALT_RECEIPT_VAULT_0_1_5,
                SALT_RECEIPT_VAULT_CODEHASH_0_1_5
            ),
            d.networks
        );
        contracts[3] = zoltuContract(
            "SaltReceiptBeacon",
            "SALT_RECEIPT_BEACON",
            RECEIPT_BEACON,
            RECEIPT_BEACON_PATH,
            two(
                CONFIG_REGISTRY_ADDRESS,
                CONFIG_REGISTRY_CODEHASH,
                SALT_RECEIPT_0_1_5,
                SALT_RECEIPT_CODEHASH_0_1_5
            ),
            d.networks
        );
        contracts[4] = zoltuContract(
            "SaltOffchainAssetReceiptVaultAuthorizerV1",
            "SALT_AUTHORIZER",
            AUTHORIZER,
            AUTHORIZER_PATH,
            one(CONFIG_REGISTRY_ADDRESS, CONFIG_REGISTRY_CODEHASH),
            d.networks
        );
        contracts[5] = factoryContract("SaltAuthorizerClone", factory[0], CLONE_UNANCHORABLE_REASON);
        contracts[6] = factoryContract("SaltToken", factory[1], REGISTRY_BEACON_PROXY_UNANCHORABLE_REASON);
        return contracts;
    }

    /// The suites the factory deploys, built for the declared networks: the authoriser clone, then the first token.
    function factorySuites(DeployDeclaration memory d) internal view returns (DeploySuite[] memory) {
        uint256[] memory chainIds = LibRainDeploy.networkChainIds(LibRainDeploy.declaredNetworkConfigs(d.networks));
        DeploySuite[] memory suites = new DeploySuite[](2);
        suites[0] = LibRainDeployCloneMechanism.cloneSuite(authoriserClone(d.networks), chainIds);
        suites[1] = LibRainDeployCloneMechanism.registryBeaconProxySuite(
            tokenProxy(LibSaltTokenConfig.saltTokenConfigs()[0], chainIds)
        );
        suites[0].networks = d.networks;
        suites[1].networks = d.networks;
        return suites;
    }

    function factorySuite(DeployDeclaration memory d, string memory suite) internal view returns (DeploySuite memory) {
        DeploySuite[] memory suites = factorySuites(d);
        for (uint256 i = 0; i < suites.length; i++) {
            if (keccak256(bytes(suites[i].suite)) == keccak256(bytes(suite))) {
                return suites[i];
            }
        }
        revert NoFactorySuite(suite);
    }

    function zoltuContract(
        string memory contractName,
        string memory constantPrefix,
        string memory suite,
        string memory artifactPath,
        DeployDependency[] memory dependencies,
        string[] memory networks
    ) internal pure returns (GeneratedContract memory) {
        return GeneratedContract({
            contractName: contractName,
            constantPrefix: constantPrefix,
            suite: suite,
            artifactPath: artifactPath,
            dependencies: LibRainDeploy.onNetworks(dependencies, networks),
            mechanismData: LibRainDeployZoltuMechanism.mechanismData(),
            unanchorableReason: ""
        });
    }

    function factoryContract(string memory contractName, DeploySuite memory suite, string memory unanchorableReason)
        internal
        view
        returns (GeneratedContract memory)
    {
        return GeneratedContract({
            contractName: contractName,
            constantPrefix: "",
            suite: suite.suite,
            artifactPath: suite.artifactPath,
            dependencies: LibLazyBytes.get(suite.dependencies),
            mechanismData: LibLazyBytes.get(suite.mechanismData),
            unanchorableReason: unanchorableReason
        });
    }

    function authoriserClone(string[] memory networks) internal pure returns (CloneDeploy memory) {
        return CloneDeploy({
            suite: AUTHORIZER_CLONE,
            factory: CLONE_FACTORY_ADDRESS,
            implementation: LibSaltAuthoriserClone.implementation(),
            data: LibSaltAuthoriserClone.cloneData(),
            initDataPerNetwork: false,
            initData: LibRainDeployClone.noInitDataPerNetwork,
            salt: SALT_AUTHORISER_CLONE_SALT,
            dependencies: LibRainDeploy.onNetworks(
                two(
                    CLONE_FACTORY_ADDRESS,
                    CLONE_FACTORY_CODEHASH,
                    LibSaltAuthoriserClone.implementation(),
                    LibSaltAuthoriserClone.implementationCodeHash()
                ),
                networks
            )
        });
    }

    function tokenProxy(TokenConfig memory config, uint256[] memory chainIds)
        internal
        pure
        returns (RegistryBeaconProxyDeploy memory)
    {
        RegistryBeaconProxyParams memory params =
            LibSaltTokenParams.tokenParam(config, chainIds, LibSaltTokenProxy.RUNTIME_CODE);
        return RegistryBeaconProxyDeploy({
            suite: tokenSuite(config),
            factory: params.factory,
            registry: params.registry,
            authority: params.authority,
            beaconName: params.beaconName,
            beaconPerNetwork: params.beaconPerNetwork,
            data: params.data,
            salt: params.salt,
            dependencies: LibSaltTokenParams.tokenDependencies(),
            runtimeCode: LibSaltTokenProxy.RUNTIME_CODE
        });
    }

    function one(address a, bytes32 aHash) internal pure returns (DeployDependency[] memory) {
        DeployDependency[] memory dependencies = new DeployDependency[](1);
        dependencies[0] = DeployDependency({deployedAddress: a, codeHash: aHash});
        return dependencies;
    }

    function two(address a, bytes32 aHash, address b, bytes32 bHash) internal pure returns (DeployDependency[] memory) {
        DeployDependency[] memory dependencies = new DeployDependency[](2);
        dependencies[0] = DeployDependency({deployedAddress: a, codeHash: aHash});
        dependencies[1] = DeployDependency({deployedAddress: b, codeHash: bHash});
        return dependencies;
    }

    /// @inheritdoc BuildScript
    function buildGeneratedPaths() internal view override returns (string[] memory) {
        string[] memory extended = LibRainDeployCloneBuild.extendedNetworksPaths(declaration());
        string[] memory paths = new string[](extended.length + 1);
        for (uint256 i = 0; i < extended.length; i++) {
            paths[i] = extended[i];
        }
        paths[extended.length] = SALT_TOKEN_PROXY_PATH;
        return paths;
    }

    /// @inheritdoc BuildScript
    function regenerateSnapshots() internal override {
        // Beacon owner and clone admin are resolved from the registry at construction; no generated code depends on the bound value.
        vm.etch(CONFIG_REGISTRY_ADDRESS, CONFIG_REGISTRY_RUNTIME_CODE);
        vm.prank(LibRegistryAuthority.ROOT_AUTHORITY);
        IConfigRegistryV5(CONFIG_REGISTRY_ADDRESS)
            .registerV5(
                LibRegistryAuthority.ROOT_AUTHORITY,
                LibSaltConfig.BEACON_INITIAL_OWNER_NAME,
                "address",
                abi.encode(address(1)),
                ""
            );
        vm.prank(LibRegistryAuthority.ROOT_AUTHORITY);
        IConfigRegistryV5(CONFIG_REGISTRY_ADDRESS)
            .registerV5(
                LibRegistryAuthority.ROOT_AUTHORITY,
                LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME,
                "address",
                abi.encode(address(1)),
                ""
            );

        DeployDeclaration memory d = declaration();
        deployBeaconImplementations(d);
        GeneratedContract[] memory contracts = checkedGeneratedContracts(d);
        for (uint256 i = 0; i < contracts.length; i++) {
            if (bytes(contracts[i].unanchorableReason).length == 0) {
                LibRainDeploySnapshot.writeSnapshot(
                    vm,
                    recordRoot(),
                    LibRainDeploySnapshot.CANDIDATE,
                    contracts[i].contractName,
                    RAIN_SPDX_LICENSE_IDENTIFIER,
                    RAIN_COPYRIGHT_TEXT,
                    vm.getCode(contracts[i].artifactPath),
                    contracts[i].dependencies
                );
            }
        }

        writeTokenProxy(d.networks[0], LibRainDeploy.networkChainIds(LibRainDeploy.declaredNetworkConfigs(d.networks)));

        for (uint256 i = 0; i < contracts.length; i++) {
            if (bytes(contracts[i].unanchorableReason).length > 0) {
                writeSuiteSnapshot(
                    d,
                    LibRainDeployDeclaration.emptyIndex(),
                    vm,
                    SnapshotFile({
                        root: recordRoot(),
                        dir: LibRainDeploySnapshot.CANDIDATE,
                        contractName: contracts[i].contractName,
                        spdxLicenseIdentifier: RAIN_SPDX_LICENSE_IDENTIFIER,
                        copyrightText: RAIN_COPYRIGHT_TEXT
                    }),
                    factorySuite(d, contracts[i].suite)
                );
            }
        }

        LibRainDeployCloneBuild.regenerateExtendedNetworks(
            Vm(address(vm)), d, RAIN_SPDX_LICENSE_IDENTIFIER, RAIN_COPYRIGHT_TEXT
        );
    }

    /// Deploys the released implementations the beacons wrap where they differ from the candidates.
    function deployBeaconImplementations(DeployDeclaration memory d) internal {
        address[2] memory implementations = [
            SALT_RECEIPT_VAULT_0_1_5,
            SALT_RECEIPT_0_1_5
        ];
        address[2] memory candidates = [
            LibRainDeploy.zoltuAddress(vm.getCode(RECEIPT_VAULT_PATH)),
            LibRainDeploy.zoltuAddress(vm.getCode(RECEIPT_PATH))
        ];
        LibRainDeploy.etchZoltuFactory(vm);
        for (uint256 i = 0; i < implementations.length; i++) {
            if (implementations[i] == candidates[i]) continue;
            bool found = false;
            for (uint256 j = 0; j < d.released.length; j++) {
                if (d.released[j].storedDeployedAddress == implementations[i]) {
                    LibRainDeploy.deployZoltu(LibLazyBytes.get(d.released[j].creationCode));
                    found = true;
                    break;
                }
            }
            if (!found) revert BeaconImplementationNotReleased(implementations[i]);
        }
    }

    /// The vault beacon is at one address on every network, so the token proxy has one runtime code.
    function writeTokenProxy(string memory network, uint256[] memory chainIds) internal {
        bytes memory code = LibRainDeployRegistryBeaconProxy.registryBeaconProxyRuntimeCodeOnNetwork(
            Vm(address(vm)),
            LibSaltTokenParams.tokenParam(LibSaltTokenConfig.saltTokenConfigs()[0], chainIds, hex"00"),
            network,
            chainIds[0],
            LibSaltTokenParams.tokenDependencies(),
            LibSaltReceiptVaultDeploy.SALT_RECEIPT_VAULT_DEPLOYED_ADDRESS.code
        );
        vm.writeFile(
            SALT_TOKEN_PROXY_PATH,
            // REUSE-IgnoreStart
            string.concat(
                "// SPDX-License-Identifier: ",
                RAIN_SPDX_LICENSE_IDENTIFIER,
                "\n// SPDX-FileCopyrightText: ",
                RAIN_COPYRIGHT_TEXT,
                // REUSE-IgnoreEnd
                "\npragma solidity ^0.8.25;\n\n// THIS FILE IS AUTOGENERATED BY THE BUILD SCRIPT. DO NOT EDIT BY HAND.\n\n",
                "library LibSaltTokenProxy {\n",
                '    bytes constant RUNTIME_CODE = hex"',
                vm.replace(vm.toString(code), "0x", ""),
                '";\n}\n'
            )
        );
    }
}
