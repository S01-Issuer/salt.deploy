// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity ^0.8.25;

import {Safe} from "safe-global-safe-smart-account-1.4.1-3/contracts/Safe.sol";
import {LibSafe} from "rain-deploy-0.1.51/src/lib/LibSafe.sol";

/// @notice No governance Safe address is pinned for the active chain.
/// @param chainId The chain id with no pinned governance Safe.
error UnsupportedChainForGovernanceSafe(uint256 chainId);

/// @title LibSafeInvariants
/// @notice The S01 governance Safe's pins — its address per chain, its owners and its threshold — and the policy
/// assertion over them. Everything generic to a Safe v1.4.1 is `rain-deploy`'s `LibSafe`.
library LibSafeInvariants {
    /// @notice Ethereum mainnet chain id.
    uint256 internal constant ETHEREUM_CHAIN_ID = 1;

    /// @notice The S01 governance Safe on Ethereum: the beacon initial owner, the vaults' RBAC owner, the authoriser
    /// initial admin and the root's approved delegate that executes the salt bundles.
    address internal constant GOVERNANCE_SAFE_ETHEREUM = 0x3840aeDaEc8e82f79d8F6a8F6ADCa271E13E0329;

    /// @notice The governance Safe's threshold.
    uint256 internal constant GOVERNANCE_SAFE_THRESHOLD = 3;

    address internal constant GOVERNANCE_SAFE_OWNER_1 = 0x4746095B1Ea1A84446d34448f44e74D3d51f92F2;
    address internal constant GOVERNANCE_SAFE_OWNER_2 = 0xceC2cb8B8EE4000FFA3F8a7f8E0Fa0A3E3DAb72d;
    address internal constant GOVERNANCE_SAFE_OWNER_3 = 0x8D5901d8aE48101B59400235ad8614A2e0510466;
    address internal constant GOVERNANCE_SAFE_OWNER_4 = 0xC1C89b7f5448F447d59f920456A9610f6b2544bC;
    address internal constant GOVERNANCE_SAFE_OWNER_5 = 0xAB92b327c97A6E7461cBd76E2a789E5e106FF87e;
    address internal constant GOVERNANCE_SAFE_OWNER_TDM = 0x5CCd3cE683b66ff271DDB8915fF528b8fcFa23c2;

    /// @notice The governance Safe's owner set.
    /// @return The owners.
    function expectedOwners() internal pure returns (address[] memory) {
        address[] memory owners = new address[](6);
        owners[0] = GOVERNANCE_SAFE_OWNER_1;
        owners[1] = GOVERNANCE_SAFE_OWNER_2;
        owners[2] = GOVERNANCE_SAFE_OWNER_3;
        owners[3] = GOVERNANCE_SAFE_OWNER_4;
        owners[4] = GOVERNANCE_SAFE_OWNER_5;
        owners[5] = GOVERNANCE_SAFE_OWNER_TDM;
        return owners;
    }

    /// @notice The governance Safe for a chain. Reverts `UnsupportedChainForGovernanceSafe` for a chain without a
    /// pinned Safe rather than falling back to another chain's address.
    /// @param chainId The active chain id (`block.chainid`).
    /// @return The chain's governance Safe.
    function safeForChainId(uint256 chainId) internal pure returns (address) {
        if (chainId == ETHEREUM_CHAIN_ID) {
            return GOVERNANCE_SAFE_ETHEREUM;
        }
        revert UnsupportedChainForGovernanceSafe(chainId);
    }

    /// @notice Assert a Safe carries the governance policy: `LibSafe.assertLockedDown`, the pinned owner set
    /// (order-insensitive) and the pinned threshold.
    /// @param safe The Safe to validate.
    function assertGovernanceSafePolicy(Safe safe) internal view {
        LibSafe.assertLockedDown(safe);
        LibSafe.assertOwnersAsSet(safe, expectedOwners());
        LibSafe.assertThreshold(safe, GOVERNANCE_SAFE_THRESHOLD);
    }

    /// @notice Resolve the active chain's governance Safe and assert it carries the governance policy.
    /// @param chainId The active chain id (`block.chainid`).
    /// @return The chain's governance Safe, proven in-policy.
    function assertActiveChainGovernanceSafe(uint256 chainId) internal view returns (address) {
        address safe = safeForChainId(chainId);
        assertGovernanceSafePolicy(Safe(payable(safe)));
        return safe;
    }
}
