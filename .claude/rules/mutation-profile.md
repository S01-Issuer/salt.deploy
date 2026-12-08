---
paths:
  - "src/**"
  - "test/**"
  - "foundry.toml"
---

# Mutation and coverage campaigns run under `FOUNDRY_PROFILE=mutation`

```bash
nix develop -c bash -c 'FOUNDRY_PROFILE=mutation forge test'
```

`SaltDeploySnapshotTest` (`test/src/abstract/SaltDeploySnapshot.t.sol`) ties
compiler output to the generated snapshot pins rather than to behaviour. Those
pins change for any edit to any source file reachable from a suite, so the test
fails under every source mutation, whether or not the mutated behaviour is
observable. A campaign run on the default profile scores every mutant `KILLED`
and measures nothing.

`[profile.mutation]` in `foundry.toml` sets `no_match_contract` to that test and
inherits everything else from `default`. The default profile keeps the pins, so
CI and releases still catch snapshot drift.
