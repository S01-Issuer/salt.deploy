// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Enum} from "safe-global-safe-smart-account-1.4.1-3/contracts/common/Enum.sol";
import {Safe} from "safe-global-safe-smart-account-1.4.1-3/contracts/Safe.sol";
import {SafeBundleScript} from "rain-deploy-0.1.53/src/abstract/SafeBundleScript.sol";
import {SafeQueueBundleScript} from "rain-deploy-0.1.53/src/abstract/SafeQueueBundleScript.sol";
import {SafeTx} from "rain-deploy-0.1.53/src/lib/LibSafeTx.sol";
import {IMigrationScript, ScriptDeclaration} from "rain-deploy-0.1.53/src/interface/IMigrationScript.sol";
import {LibSafeInvariants} from "s01-governance-0.1.1/src/lib/LibSafeInvariants.sol";
import {IAccessControl} from "@openzeppelin-contracts-5.7.0/access/IAccessControl.sol";
import {CERTIFY, DEPOSIT, WITHDRAW} from "rain-vats-0.2.33/src/abstract/OffchainAssetReceiptVault.sol";

import {
    BYTECODE_HASH as SALT_AUTHORIZER_CLONE_CODEHASH,
    DEPLOYED_ADDRESS as SALT_AUTHORIZER_CLONE_ADDRESS
} from "../src/generated/candidate/SaltAuthorizerClone.sol";
import {LibSaltGovernance} from "../src/lib/LibSaltGovernance.sol";
import {LibSaltMigrations} from "../src/lib/LibSaltMigrations.sol";

/// @notice The authoriser clone address does not hold the pinned clone code.
/// @param expected The pinned code hash.
/// @param actual The code hash at the clone address.
error UnexpectedAuthorizerCloneCodeHash(bytes32 expected, bytes32 actual);

/// @notice After the bundle, the salt Safe does not hold `role` on the authoriser clone.
/// @param role The role.
error SaltSafeRoleMissing(bytes32 role);

/// @notice This script's declaration on the salt line, after the salt config binding.
/// @return The declaration.
function grantSaltSafeRolesDeclaration() pure returns (ScriptDeclaration memory) {
    return ScriptDeclaration({id: LibSaltMigrations.GRANT_SALT_SAFE_ROLES, onto: LibSaltMigrations.BIND_SALT_CONFIG});
}

/// @title GrantSaltSafeRoles
/// @notice Authors the Ethereum governance Safe bundle that grants the salt Safe DEPOSIT, WITHDRAW and CERTIFY on the
/// authoriser clone, skipping each role it already holds, and records `LibSaltMigrations.GRANT_SALT_SAFE_ROLES` onto
/// `LibSaltMigrations.BIND_SALT_CONFIG`.
contract GrantSaltSafeRoles is SafeQueueBundleScript, IMigrationScript {
    /// @inheritdoc IMigrationScript
    function declaration(uint256) external pure returns (ScriptDeclaration memory) {
        return grantSaltSafeRolesDeclaration();
    }

    /// @inheritdoc SafeBundleScript
    function bundleName() internal pure override returns (string memory) {
        return "SALT: grant the salt Safe mint, burn and certify";
    }

    /// @inheritdoc SafeBundleScript
    function artifactPath() internal view virtual override returns (string memory) {
        return string.concat("out/20261207-grant-salt-safe-roles-", vm.toString(block.chainid), ".json");
    }

    /// @inheritdoc SafeBundleScript
    function safe() internal view override returns (Safe) {
        return Safe(payable(LibSafeInvariants.safeForChainId(block.chainid)));
    }

    /// @notice The roles the salt Safe holds on the authoriser clone: mint, burn, certify.
    /// @return The roles.
    function roles() internal pure returns (bytes32[] memory) {
        bytes32[] memory r = new bytes32[](3);
        r[0] = DEPOSIT;
        r[1] = WITHDRAW;
        r[2] = CERTIFY;
        return r;
    }

    /// @inheritdoc SafeBundleScript
    function preflight() internal view override {
        bytes32 actual = SALT_AUTHORIZER_CLONE_ADDRESS.codehash;
        if (actual != SALT_AUTHORIZER_CLONE_CODEHASH) {
            revert UnexpectedAuthorizerCloneCodeHash(SALT_AUTHORIZER_CLONE_CODEHASH, actual);
        }
        LibSaltMigrations.assertNext(
            grantSaltSafeRolesDeclaration(), LibSafeInvariants.assertActiveChainGovernanceSafe(block.chainid)
        );
    }

    /// @inheritdoc SafeBundleScript
    function authorBundle() internal view override returns (SafeTx[] memory) {
        bytes32[] memory r = roles();
        IAccessControl authorizer = IAccessControl(SALT_AUTHORIZER_CLONE_ADDRESS);
        bool[] memory needed = new bool[](r.length);
        uint256 count = 0;
        for (uint256 i = 0; i < r.length; i++) {
            needed[i] = !authorizer.hasRole(r[i], LibSaltGovernance.SALT_SAFE);
            if (needed[i]) count++;
        }
        if (count == 0) return LibSaltMigrations.recordOnlyBundle(grantSaltSafeRolesDeclaration());
        SafeTx[] memory txs = new SafeTx[](count + 1);
        uint256 j = 0;
        for (uint256 i = 0; i < r.length; i++) {
            if (needed[i]) {
                txs[j++] = SafeTx({
                    to: SALT_AUTHORIZER_CLONE_ADDRESS,
                    value: 0,
                    data: abi.encodeCall(IAccessControl.grantRole, (r[i], LibSaltGovernance.SALT_SAFE)),
                    operation: Enum.Operation.Call
                });
            }
        }
        txs[j] = LibSaltMigrations.recordTx(grantSaltSafeRolesDeclaration());
        return txs;
    }

    /// @inheritdoc SafeBundleScript
    function assertPostState() internal view override {
        bytes32[] memory r = roles();
        IAccessControl authorizer = IAccessControl(SALT_AUTHORIZER_CLONE_ADDRESS);
        for (uint256 i = 0; i < r.length; i++) {
            if (!authorizer.hasRole(r[i], LibSaltGovernance.SALT_SAFE)) revert SaltSafeRoleMissing(r[i]);
        }
        LibSaltMigrations.assertRecorded(grantSaltSafeRolesDeclaration());
        LibSafeInvariants.assertGovernanceSafePolicy(safe());
    }
}
