# GuardeFi Starter — Pre-Deployment Solidity Upgrade & ISL Verification

[![npm version](https://img.shields.io/npm/v/@guardefi/cli.svg)](https://www.npmjs.com/package/@guardefi/cli)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](./LICENSE)

Minimal Foundry starter project created by `guardefi new`—plus a spec-free UUPS example (`examples/uups-treasury/`), a copy-paste GitHub Action, and reusable Intent Specification Language (ISL) templates for [`@guardefi/cli`](https://www.npmjs.com/package/@guardefi/cli).

- **Website:** https://guardefi.net
- **Evidence Explorer:** https://guardefi.net/dashboard.html
- **Known Limitations:** https://guardefi.net/known-limitations.html
- **Repository:** https://github.com/gentianmevlani/guardefi-starter

![GuardeFi CLI storage layout comparison output](./assets/guardefi-storage-review.gif)

---

## 60-Second Quickstart (`VaultV1` → `VaultV2` / `VaultV2Backdoor`)

### Prerequisites
- **Node.js** `>= 22.12.0`
- **Foundry** (`forge`, `cast`) — [getfoundry.sh](https://getfoundry.sh/)
- **Halmos** (for symbolic checks) — `pip install halmos` (or pass `--fast` for artifact-only checks)

### 1. Install `@guardefi/cli`

```sh
npm install -g @guardefi/cli
# Scaffold this same vault anywhere with: guardefi new my-vault
```

### 2. Catch an Uncapped Mint + Frozen User Exit (`NO_SHIP`, exit `1`)

`VaultV2Backdoor` ([`src/VaultV2Backdoor.sol`](./src/VaultV2Backdoor.sol)) adds an owner-only `emergencyMint` with no supply cap and makes `withdraw(7777)` revert where `VaultV1` succeeded:

```sh
guardefi check . VaultV2Backdoor VaultV1 --isl policies/vault.isl --pretty
```

```text
GuardeFi Check  [NO_SHIP]  VaultV1 -> VaultV2Backdoor  1.59s
  ISL policies:     ./policies/vault.isl

Upgrade Surface & Layout
  [NOTE] privilege — New state-mutating entrypoint emergencyMint(uint256) expands callable surface over VaultV1.
  [NOTE] restriction — No symbolic differential execution attached: guard equivalence, role transitions, and balance preservation remain unverified.

Symbolic Intent & Exit-Liveness Proofs
  [PASS] isl.preserve.Treasury.State.totalSupply.le — Same-storage ISL getter invariant Treasury.State.totalSupply.le preserved from VaultV1 to VaultV2Backdoor.
  [FAIL] isl.transition.Treasury.State.totalSupply.le — Candidate state transition violates ISL invariant Treasury.State.totalSupply.le (caller=0xffffffffffffffffffffffffffffffffffffffff, sel=0xffcc66dc00000000000000000000000000000000000000000000000000000000, a[0]=557632, ethBal=0).
  [PASS] isl.preserve.Treasury.State.maxSingleDeposit.le — Same-storage ISL getter invariant Treasury.State.maxSingleDeposit.le preserved from VaultV1 to VaultV2Backdoor.
  [PASS] isl.transition.Treasury.State.maxSingleDeposit.le — ISL invariant Treasury.State.maxSingleDeposit.le preserved across state transitions.
  [FAIL] isl.liveness.withdraw(uint256) — Candidate introduces a revert on user exit withdraw(uint256) where VaultV1 succeeded (caller=0xffffffffffffffffffffffffffffffffffffffff, a[0]=7777, ethBal=0).

Summary
  Passed: 3  Bounded: 0  Review: 0  Notes: 2  Failed: 2
```

### 3. Verify the Honest Upgrade (`SHIP`, exit `0`)

```sh
guardefi check . VaultV2 VaultV1 --isl policies/vault.isl --pretty
guardefi storage . VaultV1 VaultV2 --pretty
```

```text
GuardeFi Check  [SHIP]  VaultV1 -> VaultV2  2.12s
  Passed: 6  Bounded: 0  Review: 0  Notes: 1  Failed: 0
```

---

## Spec-Free UUPS Proxy Example (`examples/uups-treasury/`)

[`examples/uups-treasury/src/TreasuryVault.sol`](./examples/uups-treasury/src/TreasuryVault.sol) demonstrates two proxy upgrade bugs without writing an `.isl` file:

```sh
# 1. Packed sub-slot storage shift -> NO_SHIP (6 collisions)
guardefi storage examples/uups-treasury TreasuryVaultV1 TreasuryVaultV2SlotCollision --pretty

# 2. Layout-compatible V2 that silently drops `_authorizeUpgrade` check -> NO_SHIP (~1.3s)
guardefi check examples/uups-treasury TreasuryVaultV2UnguardedUpgrade TreasuryVaultV1 --pretty

# 3. Safe V2 upgrade (10 differential symbolic properties proven) -> REVIEW (0 failures, exit 3)
guardefi check examples/uups-treasury TreasuryVaultV2 TreasuryVaultV1 --pretty
```

---

## Drop-In GitHub Action & Starter ISL Templates

- **GitHub Action:** Copy [`.github/workflows/guardefi-upgrade-gate.yml`](./.github/workflows/guardefi-upgrade-gate.yml) into your Foundry repo (`0` = `SHIP`, `1` = `NO_SHIP`, `2` = setup/build error, `3` = `REVIEW`).
- **Starter ISL Templates (`templates/`):**
  - [`templates/erc20-supply-cap.isl`](./templates/erc20-supply-cap.isl) — Token `decimals` & `totalSupply` ceiling
  - [`templates/erc20-transfer-behavior.isl`](./templates/erc20-transfer-behavior.isl) — Single-tx `transfer` balance conservation
  - [`templates/erc4626-vault-bounds.isl`](./templates/erc4626-vault-bounds.isl) — ERC-4626 `decimals`, `managementFeeBps`, and `paused`
  - [`templates/timelock-governance.isl`](./templates/timelock-governance.isl) — `TimelockController` `getMinDelay >= 86400`
  - [`templates/lending-oracle-bounds.isl`](./templates/lending-oracle-bounds.isl) — Oracle staleness & `insolventDebt == 0`

---

## Epistemic Boundaries

Halmos runs with bounded loops (`--loop 2`) and bounded storage modeling. `SHIP` covers only the listed checks and is not a substitute for a manual security audit. Full details: https://guardefi.net/known-limitations.html

## License

Apache-2.0 — see [LICENSE](./LICENSE).
