// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {SafeTx} from "rain-deploy-0.1.51/src/lib/LibSafeTx.sol";

import {GrantSaltSafeRoles} from "../../script/20261207-grant-salt-safe-roles.s.sol";

/// @dev Tags the artifact path because `run()` rewrites it and tests run in parallel.
contract GrantSaltSafeRolesHarness is GrantSaltSafeRoles {
    string internal sArtifactTag;

    constructor(string memory artifactTag) {
        sArtifactTag = artifactTag;
    }

    /// @inheritdoc GrantSaltSafeRoles
    function artifactPath() internal view override returns (string memory) {
        return vm.replace(super.artifactPath(), ".json", string.concat("-", sArtifactTag, ".json"));
    }

    function callPreflight() external view {
        preflight();
    }

    function callAuthorBundle() external view returns (SafeTx[] memory) {
        return authorBundle();
    }

    function callAssertPostState() external view {
        assertPostState();
    }

    function callArtifactPath() external view returns (string memory) {
        return artifactPath();
    }

    function callScriptArtifactPath() external view returns (string memory) {
        return GrantSaltSafeRoles.artifactPath();
    }
}
