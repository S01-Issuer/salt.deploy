// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {Test} from "forge-std-1.17.0/src/Test.sol";
import {Vm, VmSafe} from "forge-std-1.17.0/src/Vm.sol";
import {SupportedNetwork} from "rain-deploy-0.1.50/src/lib/LibRainDeploy.sol";

import {LibSaltMigrations} from "../../src/lib/LibSaltMigrations.sol";

/// @title WorkflowChoicesTest
/// @notice The `run-script` dispatch choices name existing scripts and the networks with a salt line, and every
/// script is offered.
contract WorkflowChoicesTest is Test {
    string internal constant RUN_SCRIPT = ".github/workflows/run-script.yaml";

    function indentation(string memory line) internal pure returns (uint256) {
        bytes memory raw = bytes(line);
        uint256 i = 0;
        while (i < raw.length && raw[i] == " ") {
            i++;
        }
        return i;
    }

    function isInert(string memory line) internal pure returns (bool) {
        bytes memory trimmed = bytes(vm.trim(line));
        return trimmed.length == 0 || trimmed[0] == "#";
    }

    /// `value` without a trailing ` # ...` comment and without one pair of enclosing single or double quotes.
    function unquote(string memory value) internal pure returns (string memory) {
        string[] memory commented = vm.split(value, " #");
        bytes memory raw = bytes(vm.trim(commented[0]));
        bool single = raw.length >= 2 && raw[0] == "'" && raw[raw.length - 1] == "'";
        bool double = raw.length >= 2 && raw[0] == '"' && raw[raw.length - 1] == '"';
        if (single || double) {
            bytes memory inner = new bytes(raw.length - 2);
            for (uint256 i = 0; i < inner.length; i++) {
                inner[i] = raw[i + 1];
            }
            return string(inner);
        }
        return string(raw);
    }

    /// The `options` of `input` in `workflow`.
    function choices(string memory workflow, string memory input) internal view returns (string[] memory) {
        return choicesIn(workflow, vm.readFile(workflow), input);
    }

    /// The index of the line of `input` directly under the first `inputs:` of `lines`, read from `workflow`.
    function inputLine(string memory workflow, string[] memory lines, string memory input)
        internal
        pure
        returns (uint256)
    {
        uint256 i = 0;
        while (i < lines.length && keccak256(bytes(vm.trim(lines[i]))) != keccak256("inputs:")) {
            i++;
        }
        assertTrue(i < lines.length, string.concat(workflow, " has no inputs"));
        uint256 inputsIndentation = indentation(lines[i]);
        i++;
        bytes32 header = keccak256(bytes(string.concat(input, ":")));
        uint256 childIndentation = 0;
        bool matched = false;
        for (; i < lines.length; i++) {
            if (isInert(lines[i])) {
                continue;
            }
            if (indentation(lines[i]) <= inputsIndentation) {
                break;
            }
            if (childIndentation == 0) {
                childIndentation = indentation(lines[i]);
            }
            if (indentation(lines[i]) == childIndentation && keccak256(bytes(vm.trim(lines[i]))) == header) {
                matched = true;
                break;
            }
        }
        assertTrue(matched, string.concat(workflow, " has no input ", input));
        return i;
    }

    /// The `options` of `input` in the workflow text `text`, read from `workflow`.
    function choicesIn(string memory workflow, string memory text, string memory input)
        internal
        pure
        returns (string[] memory)
    {
        string[] memory lines = vm.split(text, "\n");
        uint256 i = inputLine(workflow, lines, input);
        uint256 inputIndentation = indentation(lines[i]);
        i++;
        while (i < lines.length && keccak256(bytes(vm.trim(lines[i]))) != keccak256("options:")) {
            assertTrue(isInert(lines[i]) || indentation(lines[i]) > inputIndentation, "options outside the input");
            i++;
        }
        assertTrue(i < lines.length, string.concat(workflow, " input ", input, " has no options"));
        uint256 optionsIndentation = indentation(lines[i]);
        i++;
        string[] memory found = new string[](lines.length - i);
        uint256 count = 0;
        for (; i < lines.length; i++) {
            if (isInert(lines[i])) {
                continue;
            }
            if (indentation(lines[i]) <= optionsIndentation) {
                break;
            }
            bytes memory item = bytes(vm.trim(lines[i]));
            assertTrue(
                item.length >= 2 && item[0] == "-" && item[1] == " ",
                string.concat(workflow, " input ", input, " has a line that is not a choice")
            );
            bytes memory choice = new bytes(item.length - 2);
            for (uint256 j = 0; j < choice.length; j++) {
                choice[j] = item[j + 2];
            }
            found[count] = unquote(vm.trim(string(choice)));
            count++;
        }
        assertTrue(count > 0, string.concat(workflow, " input ", input, " lists nothing"));
        assembly ("memory-safe") {
            mstore(found, count)
        }
        return found;
    }

    function contains(string[] memory list, string memory value) internal pure returns (bool) {
        for (uint256 i = 0; i < list.length; i++) {
            if (keccak256(bytes(list[i])) == keccak256(bytes(value))) {
                return true;
            }
        }
        return false;
    }

    /// Each of `scripts` is a script under `script/`, once.
    function assertScripts(string memory workflow, string[] memory scripts) internal view {
        for (uint256 i = 0; i < scripts.length; i++) {
            assertTrue(
                vm.exists(string.concat("script/", scripts[i], ".s.sol")),
                string.concat(workflow, " lists ", scripts[i])
            );
            for (uint256 j = i + 1; j < scripts.length; j++) {
                assertTrue(
                    keccak256(bytes(scripts[i])) != keccak256(bytes(scripts[j])),
                    string.concat(workflow, " repeats ", scripts[i])
                );
            }
        }
    }

    /// `networks` are exactly the networks with a salt line.
    function assertNetworks(string memory workflow, string[] memory networks) internal pure {
        SupportedNetwork[] memory lines = LibSaltMigrations.lineNetworks();
        assertEq(networks.length, lines.length, string.concat(workflow, " network count"));
        for (uint256 i = 0; i < lines.length; i++) {
            assertTrue(contains(networks, lines[i].name), string.concat(workflow, " misses ", lines[i].name));
        }
    }

    /// Each `run-script` choice is a script under `script/`, once.
    function testRunScriptChoicesAreScripts() external view {
        assertScripts(RUN_SCRIPT, choices(RUN_SCRIPT, "script"));
    }

    /// `run-script` offers exactly the networks with a salt line.
    function testNetworkChoicesAreTheLineNetworks() external view {
        assertNetworks(RUN_SCRIPT, choices(RUN_SCRIPT, "network"));
    }

    /// Every script under `script/` is offered by `run-script`.
    function testEveryScriptIsDispatchable() external view {
        assertOffered(scriptNames(vm.readDir("script", 2)), choices(RUN_SCRIPT, "script"));
    }

    /// The names of the `.s.sol` scripts among `entries`, each directly under `script/`; there is at least one.
    function scriptNames(Vm.DirEntry[] memory entries) internal pure returns (string[] memory) {
        string[] memory names = new string[](entries.length);
        uint256 count = 0;
        for (uint256 i = 0; i < entries.length; i++) {
            string memory path = entries[i].path;
            if (!vm.contains(path, ".s.sol")) {
                continue;
            }
            assertTrue(entries[i].depth == 1, string.concat("nested script ", path));
            string[] memory parts = vm.split(path, "/");
            names[count] = vm.replace(parts[parts.length - 1], ".s.sol", "");
            count++;
        }
        assertTrue(count > 0, "no scripts");
        assembly ("memory-safe") {
            mstore(names, count)
        }
        return names;
    }

    /// Each of `names` is in `run`.
    function assertOffered(string[] memory names, string[] memory run) internal pure {
        for (uint256 i = 0; i < names.length; i++) {
            assertTrue(contains(run, names[i]), string.concat("no workflow offers ", names[i]));
        }
    }

    function externalChoicesIn(string memory text, string memory input) external pure returns (string[] memory) {
        return choicesIn("fixture", text, input);
    }

    function externalAssertScripts(string[] memory scripts) external view {
        assertScripts("fixture", scripts);
    }

    function externalAssertNetworks(string[] memory networks) external pure {
        assertNetworks("fixture", networks);
    }

    function externalAssertOffered(string[] memory names, string[] memory run) external pure {
        assertOffered(names, run);
    }

    function externalScriptNames(Vm.DirEntry[] memory entries) external pure returns (string[] memory) {
        return scriptNames(entries);
    }

    function one(string memory value) internal pure returns (string[] memory) {
        string[] memory list = new string[](1);
        list[0] = value;
        return list;
    }

    /// The parser reads an input's list, skips comments, unquotes, and stops at the next key.
    function testChoicesReadTheInputsList() external view {
        string[] memory found = this.externalChoicesIn(
            "on:\n  workflow_dispatch:\n    inputs:\n      network:\n        type: choice\n        options:\n"
            "          # a comment\n          - 'base'\n\n          - bsc\n      sig:\n        options:\n          - run()\n",
            "network"
        );
        assertEq(found.length, 2, "two networks");
        assertEq(found[0], "base", "unquoted");
        assertEq(found[1], "bsc", "after a blank line");
    }

    /// Double quotes and a trailing comment are stripped from a choice.
    function testChoicesStripDoubleQuotesAndComments() external view {
        string[] memory found = this.externalChoicesIn(
            "inputs:\n  script:\n    options:\n      - \"20261205-bind-salt-config\"\n"
            "      - 20261207-grant-salt-safe-roles # the roles\n  network:\n",
            "script"
        );
        assertEq(found.length, 2, "two choices");
        assertEq(found[0], "20261205-bind-salt-config", "double quotes");
        assertEq(found[1], "20261207-grant-salt-safe-roles", "comment");
    }

    /// A line inside the options block that is not a choice is refused rather than ending the list.
    function testChoicesRefuseAStrayLine() external {
        vm.expectRevert(bytes("fixture input script has a line that is not a choice"));
        this.externalChoicesIn("inputs:\n  script:\n    options:\n      - a\n        continued\n      - b\n", "script");
    }

    /// An input without options, or without its key, is refused.
    function testChoicesRefuseAMissingList() external {
        vm.expectRevert(bytes("fixture has no input script"));
        this.externalChoicesIn("inputs:\n  network:\n    options:\n      - base\n", "script");
        vm.expectRevert(bytes("fixture input script has no options"));
        this.externalChoicesIn("inputs:\n  script:\n    type: choice\n", "script");
        vm.expectRevert(bytes("options outside the input"));
        this.externalChoicesIn("inputs:\n  script:\n  network:\n    options:\n      - base\n", "script");
        vm.expectRevert(bytes("fixture input script lists nothing"));
        this.externalChoicesIn("inputs:\n  script:\n    options:\n  network: x\n", "script");
    }

    /// A choice with no script and a repeated choice are refused.
    function testScriptChoicesRefuseABadEntry() external {
        vm.expectRevert(bytes("fixture lists 29990101-no-such-script"));
        this.externalAssertScripts(one("29990101-no-such-script"));
        string[] memory repeated = new string[](2);
        repeated[0] = "20261205-bind-salt-config";
        repeated[1] = "20261205-bind-salt-config";
        vm.expectRevert(bytes("fixture repeats 20261205-bind-salt-config"));
        this.externalAssertScripts(repeated);
    }

    /// A missing or extra network is refused.
    function testNetworkChoicesRefuseAnotherSet() external {
        vm.expectRevert(bytes("fixture misses ethereum"));
        this.externalAssertNetworks(one("base"));
        string[] memory two = new string[](2);
        two[0] = "ethereum";
        two[1] = "base";
        vm.expectRevert(bytes("fixture network count: 2 != 1"));
        this.externalAssertNetworks(two);
    }

    /// The script list refuses no scripts and a script nested under `script/`.
    function testScriptNamesRefuseNoScriptsAndNestedScripts() external {
        Vm.DirEntry[] memory entries = new Vm.DirEntry[](2);
        entries[0] =
            VmSafe.DirEntry({errorMessage: "", path: "script/Build.sol", depth: 1, isDir: false, isSymlink: false});
        entries[1] = VmSafe.DirEntry({
            errorMessage: "", path: "script/20990101-top.s.sol", depth: 1, isDir: false, isSymlink: false
        });
        string[] memory names = this.externalScriptNames(entries);
        assertEq(names.length, 1, "one script");
        assertEq(names[0], "20990101-top", "its name");
        Vm.DirEntry[] memory none = new Vm.DirEntry[](1);
        none[0] = entries[0];
        vm.expectRevert(bytes("no scripts"));
        this.externalScriptNames(none);
        entries[1] = VmSafe.DirEntry({
            errorMessage: "", path: "script/x/20990101-nested.s.sol", depth: 2, isDir: false, isSymlink: false
        });
        vm.expectRevert(bytes("nested script script/x/20990101-nested.s.sol"));
        this.externalScriptNames(entries);
    }

    /// The list ends at a key level with `options:`, and a trailing comment is stripped after any spaces.
    function testChoicesStopAtASiblingKeyAndStripSpacedComments() external view {
        string[] memory found = this.externalChoicesIn(
            "inputs:\n  network:\n    options:\n      - base  # two spaces\n      - 'bsc'  # quoted\n    default: base\n"
            "  sig: x\n",
            "network"
        );
        assertEq(found.length, 2, "two networks");
        assertEq(found[0], "base", "comment after two spaces");
        assertEq(found[1], "bsc", "quoted, comment after two spaces");
    }

    /// A line in the options block that does not start with a dash is refused.
    function testChoicesRefuseALineWithoutADash() external {
        vm.expectRevert(bytes("fixture input network has a line that is not a choice"));
        this.externalChoicesIn("inputs:\n  network:\n    options:\n      - base\n      x bsc\n", "network");
    }

    /// Only an input directly under the first `inputs:` is read, not a key of the same name elsewhere.
    function testChoicesReadTheDispatchInput() external view {
        string[] memory found = this.externalChoicesIn(
            "jobs:\n  script:\n    options:\n      - wrong\non:\n  workflow_dispatch:\n    inputs:\n      script:\n"
            "        options:\n          - right\n",
            "script"
        );
        assertEq(found.length, 1, "one choice");
        assertEq(found[0], "right", "the dispatch input");
    }

    /// A workflow without `inputs:`, or whose inputs end before the input, is refused.
    function testChoicesRefuseAnInputOutsideInputs() external {
        vm.expectRevert(bytes("fixture has no inputs"));
        this.externalChoicesIn("jobs:\n  script:\n    options:\n      - a\n", "script");
        vm.expectRevert(bytes("fixture has no input script"));
        this.externalChoicesIn(
            "on:\n  inputs:\n    network:\n      options:\n        - base\njobs:\n  script:\n", "script"
        );
    }

    /// The input search skips blank lines and comments, and ends at the first key at or above the level of `inputs:`.
    function testChoicesSearchOnlyTheInputsBlock() external {
        string[] memory found = this.externalChoicesIn(
            "on:\n  workflow_dispatch:\n    inputs:\n\n# a comment\n      script:\n        options:\n          - right\n",
            "script"
        );
        assertEq(found.length, 1, "one choice");
        assertEq(found[0], "right", "past a blank line and a comment");
        vm.expectRevert(bytes("fixture has no input script"));
        this.externalChoicesIn(
            "on:\n  workflow_call:\n    inputs:\n      network:\n        options:\n          - base\n"
            "    secrets:\n      script:\n        options:\n          - wrong\n",
            "script"
        );
        vm.expectRevert(bytes("fixture has no input script"));
        this.externalChoicesIn(
            "on:\n  workflow_dispatch:\n    inputs:\n      network:\n        options:\n          - base\n"
            "  workflow_call:\n    inputs:\n      script:\n        options:\n          - wrong\n",
            "script"
        );
    }

    /// A key of the input's name that ends the `inputs:` block, or follows an empty block, is not the input.
    function testChoicesRefuseTheKeyThatEndsTheBlock() external {
        vm.expectRevert(bytes("fixture has no input script"));
        this.externalChoicesIn(
            "on:\n  workflow_dispatch:\n    inputs:\n      network:\n        options:\n          - base\n"
            "    script:\n      options:\n        - wrong\n",
            "script"
        );
        vm.expectRevert(bytes("fixture has no input script"));
        this.externalChoicesIn(
            "inputs:\n  network:\n    options:\n      - base\nscript:\n  options:\n    - wrong\n", "script"
        );
        vm.expectRevert(bytes("fixture has no input script"));
        this.externalChoicesIn("inputs:\nscript:\n  options:\n    - wrong\n", "script");
    }

    /// A key of the input's name nested under another input is not the input.
    function testChoicesReadOnlyAChildOfInputs() external {
        vm.expectRevert(bytes("fixture has no input script"));
        this.externalChoicesIn("inputs:\n  network:\n    script:\n      options:\n        - x\n", "script");
    }

    /// The parser trims an item's value, keeps an unterminated quote, and refuses an item that is not `- <value>`.
    function testChoicesReadEdgeItems() external {
        string[] memory found = this.externalChoicesIn(
            "inputs:\n  network:\n    options:\n      -   base\n      - 'bsc\n      - \"eth\n  sig: x\n", "network"
        );
        assertEq(found.length, 3, "three items");
        assertEq(found[0], "base", "trimmed");
        assertEq(found[1], "'bsc", "unterminated single quote kept");
        assertEq(found[2], "\"eth", "unterminated double quote kept");
        vm.expectRevert(bytes("fixture input network has a line that is not a choice"));
        this.externalChoicesIn("inputs:\n  network:\n    options:\n      - base\n      -xethereum\n", "network");
        vm.expectRevert(bytes("fixture input network has a line that is not a choice"));
        this.externalChoicesIn("inputs:\n  network:\n    options:\n      - base\n      -\n      - bsc\n", "network");
    }

    /// A script `run-script` does not offer is refused.
    function testAScriptNoWorkflowOffersIsRefused() external {
        this.externalAssertOffered(one("20261205-bind-salt-config"), one("20261205-bind-salt-config"));
        vm.expectRevert(bytes("no workflow offers 20261207-grant-salt-safe-roles"));
        this.externalAssertOffered(one("20261207-grant-salt-safe-roles"), one("20261205-bind-salt-config"));
    }
}
