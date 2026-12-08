// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {DeploySuite} from "rain-deploy-0.1.54/src/abstract/RainDeploySuitesBase.sol";
import {IConfigRegistryV5} from "rain-deploy-0.1.54/src/interface/IConfigRegistryV5.sol";
import {LibConfigRegistry} from "rain-deploy-0.1.54/src/lib/LibConfigRegistry.sol";
import {SupportedNetwork} from "rain-deploy-0.1.54/src/lib/LibRainDeploy.sol";
import {LibRegistryAuthority} from "rain-deploy-0.1.54/src/lib/LibRegistryAuthority.sol";
import {IAuthorizeV1} from "rain-vats-0.2.34/src/interface/IAuthorizeV1.sol";
import {
    NonCanonicalRbac,
    OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE,
    OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE_HASH,
    OffchainAssetReceiptVaultRbacV1
} from "rain-vats-0.2.34/src/lib/LibOffchainAssetReceiptVaultRbac.sol";
import {
    RbacAuthorizerMismatch,
    RbacOwnerMismatch,
    ReceiptBeaconMismatch,
    VaultBeaconMismatch
} from "../../script/Deploy.sol";
import {DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS} from "../../src/generated/candidate/SaltAuthorizerClone.sol";
import {LibSaltConfig} from "../../src/lib/LibSaltConfig.sol";
import {LibSafeInvariants} from "s01-governance-0.1.2/src/lib/LibSafeInvariants.sol";
import {LibSaltReceiptBeaconDeploy} from "../../src/lib/LibSaltReceiptBeaconDeploy.sol";
import {LibSaltReceiptVaultBeaconDeploy} from "../../src/lib/LibSaltReceiptVaultBeaconDeploy.sol";
import {LibTestDeploy} from "../lib/LibTestDeploy.sol";
import {DeployPreDeployCheckHarness} from "./DeployPreDeployCheckHarness.sol";

contract DeployTokenBindingsTest is Test {
    address internal constant VAULT_BEACON = LibSaltReceiptVaultBeaconDeploy.SALT_RECEIPT_VAULT_BEACON_DEPLOYED_ADDRESS;
    address internal constant RECEIPT_BEACON = LibSaltReceiptBeaconDeploy.SALT_RECEIPT_BEACON_DEPLOYED_ADDRESS;
    address internal constant SAFE = LibSafeInvariants.GOVERNANCE_SAFE_ETHEREUM;

    DeployPreDeployCheckHarness internal harness;
    /// `abi.encode`d, so `check` makes no external call before the one a revert is expected from.
    bytes[] internal sSuites;
    bytes internal sRevertData;
    SupportedNetwork internal sNetwork;

    function setUp() external {
        harness = new DeployPreDeployCheckHarness();
        LibTestDeploy.etchConfigRegistry(vm);
        load(harness.tokenSuiteName());
        SupportedNetwork[] memory networks = harness.deployNetworkConfigs();
        assertEq(networks.length, 1, "networks");
        sNetwork = networks[0];
    }

    function load(string memory name) internal {
        DeploySuite[] memory tagged = harness.taggedSuites(name);
        assertGt(tagged.length, 0, "tagged");
        for (uint256 i = 0; i < tagged.length; i++) {
            assertNotEq(keccak256(bytes(tagged[i].suite)), keccak256(bytes(name)), "untagged");
            sSuites.push(abi.encode(tagged[i]));
        }
    }

    function expect(bytes memory revertData) internal {
        sRevertData = revertData;
    }

    /// Checks every released key, expecting `sRevertData` from each when set.
    function check() internal {
        for (uint256 i = 0; i < sSuites.length; i++) {
            if (sRevertData.length > 0) {
                vm.expectRevert(sRevertData);
            }
            harness.exposedPreDeployCheck(abi.decode(sSuites[i], (DeploySuite)), sNetwork);
        }
    }

    function bindAddress(bytes32 name, address value) internal {
        LibTestDeploy.bind(vm, LibRegistryAuthority.ROOT_AUTHORITY, name, "address", abi.encode(value));
    }

    function bindRbacValue(bytes memory value) internal {
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.RBAC_NAME,
            OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE,
            value
        );
    }

    function bindRbac(address owner, address authorizer) internal {
        bindRbacValue(abi.encode(OffchainAssetReceiptVaultRbacV1({owner: owner, authorizer: IAuthorizeV1(authorizer)})));
    }

    function bindBeacons() internal {
        bindAddress(LibSaltConfig.VAULT_BEACON_NAME, VAULT_BEACON);
        bindAddress(LibSaltConfig.RECEIPT_BEACON_NAME, RECEIPT_BEACON);
    }

    function expectNotRegistered(bytes32 name) internal {
        expect(
            abi.encodeWithSelector(
                IConfigRegistryV5.NameNotRegistered.selector, LibRegistryAuthority.ROOT_AUTHORITY, name
            )
        );
    }

    function testTokenAcceptsThePinnedBindings() external {
        bindBeacons();
        bindRbac(SAFE, SALT_AUTHORIZER_CLONE_ADDRESS);
        check();
    }

    function testTokenRefusesUnboundVaultBeacon() external {
        bindAddress(LibSaltConfig.RECEIPT_BEACON_NAME, RECEIPT_BEACON);
        bindRbac(SAFE, SALT_AUTHORIZER_CLONE_ADDRESS);
        expectNotRegistered(LibSaltConfig.VAULT_BEACON_NAME);
        check();
    }

    function testFuzzTokenRefusesAnyOtherVaultBeacon(address bound) external {
        vm.assume(bound != VAULT_BEACON);
        bindAddress(LibSaltConfig.VAULT_BEACON_NAME, bound);
        bindAddress(LibSaltConfig.RECEIPT_BEACON_NAME, RECEIPT_BEACON);
        bindRbac(SAFE, SALT_AUTHORIZER_CLONE_ADDRESS);
        expect(abi.encodeWithSelector(VaultBeaconMismatch.selector, bound, VAULT_BEACON));
        check();
    }

    function testTokenRefusesUnboundReceiptBeacon() external {
        bindAddress(LibSaltConfig.VAULT_BEACON_NAME, VAULT_BEACON);
        bindRbac(SAFE, SALT_AUTHORIZER_CLONE_ADDRESS);
        expectNotRegistered(LibSaltConfig.RECEIPT_BEACON_NAME);
        check();
    }

    function testFuzzTokenRefusesAnyOtherReceiptBeacon(address bound) external {
        vm.assume(bound != RECEIPT_BEACON);
        bindAddress(LibSaltConfig.VAULT_BEACON_NAME, VAULT_BEACON);
        bindAddress(LibSaltConfig.RECEIPT_BEACON_NAME, bound);
        bindRbac(SAFE, SALT_AUTHORIZER_CLONE_ADDRESS);
        expect(abi.encodeWithSelector(ReceiptBeaconMismatch.selector, bound, RECEIPT_BEACON));
        check();
    }

    function testTokenRefusesBeaconBindingOfAnotherValueType() external {
        LibTestDeploy.bind(
            vm,
            LibRegistryAuthority.ROOT_AUTHORITY,
            LibSaltConfig.VAULT_BEACON_NAME,
            "bytes32",
            abi.encode(VAULT_BEACON)
        );
        bindAddress(LibSaltConfig.RECEIPT_BEACON_NAME, RECEIPT_BEACON);
        bindRbac(SAFE, SALT_AUTHORIZER_CLONE_ADDRESS);
        expect(
            abi.encodeWithSelector(
                LibConfigRegistry.ValueTypeMismatch.selector,
                LibRegistryAuthority.ROOT_AUTHORITY,
                LibSaltConfig.VAULT_BEACON_NAME,
                keccak256("address"),
                keccak256("bytes32")
            )
        );
        check();
    }

    function testTokenRefusesUnboundRbac() external {
        bindBeacons();
        expectNotRegistered(LibSaltConfig.RBAC_NAME);
        check();
    }

    function testTokenRefusesRbacOfAnotherValueType() external {
        bindBeacons();
        LibTestDeploy.bind(
            vm, LibRegistryAuthority.ROOT_AUTHORITY, LibSaltConfig.RBAC_NAME, "address", abi.encode(SAFE)
        );
        expect(
            abi.encodeWithSelector(
                LibConfigRegistry.ValueTypeMismatch.selector,
                LibRegistryAuthority.ROOT_AUTHORITY,
                LibSaltConfig.RBAC_NAME,
                OFFCHAIN_ASSET_RECEIPT_VAULT_RBAC_V1_VALUE_TYPE_HASH,
                keccak256("address")
            )
        );
        check();
    }

    function testFuzzTokenRefusesNonCanonicalRbac(bytes memory extra) external {
        vm.assume(extra.length > 0);
        bindBeacons();
        bindRbacValue(abi.encodePacked(abi.encode(SAFE, SALT_AUTHORIZER_CLONE_ADDRESS), extra));
        expect(
            abi.encodeWithSelector(
                NonCanonicalRbac.selector, LibRegistryAuthority.ROOT_AUTHORITY, LibSaltConfig.RBAC_NAME
            )
        );
        check();
    }

    function testFuzzTokenRefusesAnyOtherRbacOwner(address owner) external {
        vm.assume(owner != SAFE);
        bindBeacons();
        bindRbac(owner, SALT_AUTHORIZER_CLONE_ADDRESS);
        expect(abi.encodeWithSelector(RbacOwnerMismatch.selector, owner, SAFE));
        check();
    }

    function testFuzzTokenRefusesAnyOtherRbacAuthorizer(address authorizer) external {
        vm.assume(authorizer != SALT_AUTHORIZER_CLONE_ADDRESS);
        bindBeacons();
        bindRbac(SAFE, authorizer);
        expect(
            abi.encodeWithSelector(RbacAuthorizerMismatch.selector, authorizer, SALT_AUTHORIZER_CLONE_ADDRESS)
        );
        check();
    }

    function testTokenIgnoresTheInitialOwnerAndAdminBindings() external {
        bindBeacons();
        bindRbac(SAFE, SALT_AUTHORIZER_CLONE_ADDRESS);
        bindAddress(LibSaltConfig.BEACON_INITIAL_OWNER_NAME, address(1));
        bindAddress(LibSaltConfig.AUTHORISER_INITIAL_ADMIN_NAME, address(1));
        check();
    }
}
