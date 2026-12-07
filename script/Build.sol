// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Vm} from "forge-std-1.17.0/src/Vm.sol";
import {RAIN_COPYRIGHT_TEXT, RAIN_SPDX_LICENSE_IDENTIFIER} from "rain-sol-codegen-0.1.39/src/lib/LibCodeGen.sol";
import {BuildScript, GeneratedContract} from "rain-deploy-0.1.50/src/abstract/BuildScript.sol";
import {DeployDeclaration, SnapshotFile} from "rain-deploy-0.1.50/src/abstract/RainDeploySuitesBase.sol";
import {LibRainDeployDeclaration} from "rain-deploy-0.1.50/src/lib/LibRainDeployDeclaration.sol";
import {LibRainDeploySnapshot} from "rain-deploy-0.1.50/src/lib/LibRainDeploySnapshot.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.50/src/lib/LibRegistryAuthority.sol";
import {IConfigRegistryV5} from "rain-deploy-0.1.50/src/interface/IConfigRegistryV5.sol";
import {
    DEPLOYED_ADDRESS as CONFIG_REGISTRY_ADDRESS,
    RUNTIME_CODE as CONFIG_REGISTRY_RUNTIME_CODE
} from "rain-deploy-0.1.50/src/generated/0_1_29/ConfigRegistry.sol";
import {LibCloneCandidates} from "rain-factory-0.2.28/src/lib/LibCloneCandidates.sol";
import {LibRainDeployCloneBuild} from "rain-factory-0.2.28/src/lib/LibRainDeployCloneBuild.sol";
import {LibRainDeployRegistryBeaconProxy} from "rain-factory-0.2.28/src/lib/LibRainDeployRegistryBeaconProxy.sol";
import {SaltDeploySuites} from "../src/abstract/SaltDeploySuites.sol";
import {LibSaltConfig} from "../src/lib/LibSaltConfig.sol";
import {LibSaltTokenConfig} from "../src/lib/LibSaltTokenConfig.sol";
import {LibSaltTokenParams} from "../src/lib/LibSaltTokenParams.sol";

string constant SALT_TOKEN_PROXY_PATH = "src/generated/LibSaltTokenProxy.sol";

contract Build is BuildScript, SaltDeploySuites {
    /// @inheritdoc BuildScript
    function generatedContracts(DeployDeclaration memory d)
        internal
        pure
        override
        returns (GeneratedContract[] memory)
    {
        GeneratedContract[] memory contracts = new GeneratedContract[](7);
        contracts[0] = GeneratedContract({
            contractName: "SaltReceiptVault",
            constantPrefix: "SALT_RECEIPT_VAULT",
            candidate: declaredCandidate(d, RECEIPT_VAULT)
        });
        contracts[1] = GeneratedContract({
            contractName: "SaltReceipt", constantPrefix: "SALT_RECEIPT", candidate: declaredCandidate(d, RECEIPT)
        });
        contracts[2] = GeneratedContract({
            contractName: "SaltReceiptVaultBeacon",
            constantPrefix: "SALT_RECEIPT_VAULT_BEACON",
            candidate: declaredCandidate(d, RECEIPT_VAULT_BEACON)
        });
        contracts[3] = GeneratedContract({
            contractName: "SaltReceiptBeacon",
            constantPrefix: "SALT_RECEIPT_BEACON",
            candidate: declaredCandidate(d, RECEIPT_BEACON)
        });
        contracts[4] = GeneratedContract({
            contractName: "SaltOffchainAssetReceiptVaultAuthorizerV1",
            constantPrefix: "SALT_AUTHORIZER",
            candidate: declaredCandidate(d, AUTHORIZER)
        });
        contracts[5] = GeneratedContract({
            contractName: "SaltAuthorizerClone", constantPrefix: "", candidate: declaredCandidate(d, AUTHORIZER_CLONE)
        });
        contracts[6] = GeneratedContract({
            contractName: "SaltToken",
            constantPrefix: "",
            candidate: declaredCandidate(
                d, string.concat(TOKEN_PREFIX, lowercase(LibSaltTokenConfig.saltTokenConfigs()[0].symbol))
            )
        });
        return contracts;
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
        GeneratedContract[] memory contracts = checkedGeneratedContracts(d);
        for (uint256 i = 0; i < contracts.length; i++) {
            if (bytes(contracts[i].candidate.unanchorableReason).length == 0) {
                LibRainDeploySnapshot.writeSnapshot(
                    vm,
                    recordRoot(),
                    LibRainDeploySnapshot.CANDIDATE,
                    contracts[i].contractName,
                    RAIN_SPDX_LICENSE_IDENTIFIER,
                    RAIN_COPYRIGHT_TEXT,
                    vm.getCode(contracts[i].candidate.snapshot.artifactPath),
                    contracts[i].candidate.snapshot.dependencies
                );
            }
        }

        writeTokenProxy(LibCloneCandidates.chainIds(d));

        for (uint256 i = 0; i < contracts.length; i++) {
            if (bytes(contracts[i].candidate.unanchorableReason).length > 0) {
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
                    contracts[i].candidate.snapshot
                );
            }
        }

        LibRainDeployCloneBuild.regenerateExtendedNetworks(
            Vm(address(vm)), d, RAIN_SPDX_LICENSE_IDENTIFIER, RAIN_COPYRIGHT_TEXT
        );
    }

    /// The vault beacon is at one address on every network, so the token proxy has one runtime code.
    function writeTokenProxy(uint256[] memory chainIds) internal {
        bytes memory code = LibRainDeployRegistryBeaconProxy.registryBeaconProxyRuntimeCodeOnNetwork(
            Vm(address(vm)),
            LibSaltTokenParams.tokenParam(LibSaltTokenConfig.saltTokenConfigs()[0], chainIds, hex"00"),
            LibSaltTokenParams.tokenDependencies(),
            chainIds[0]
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
