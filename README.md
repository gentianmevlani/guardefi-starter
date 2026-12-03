# GuardeFi Starter — Pre-Deployment Solidity Upgrade & ISL Verification

[![npm version](https://img.shields.io/npm/v/@guardefi/cli.svg)](https://www.npmjs.com/package/@guardefi/cli)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](./LICENSE)

Minimal Foundry starter repository demonstrating pre-deployment proxy upgrade verification, storage layout diffing, spec-free differential symbolic checks (Halmos), and Intent Specification Language (ISL) policies using [`@guardefi/cli`](https://www.npmjs.com/package/@guardefi/cli).

- **Website & Evidence Explorer:** https://guardefi.net
- **Benchmark Dataset (SHA-256 Provenance):** https://guardefi.net/dashboard.html
- **Known Epistemic Boundaries:** https://guardefi.net/known-limitations.html
- **Repository:** https://github.com/gentianmevlani/guardefi-starter

![GuardeFi CLI storage layout comparison output](./assets/guardefi-storage-review.gif)

---

## Why Storage Checks Alone Miss Upgrade Exploits

Static slot checkers catch storage collisions, **but pass upgrades that silently drop authorization guards** (such as UUPS `_authorizeUpgrade` omissions, uninitialized implementation takeovers, or weakened role modifiers).

This repository includes four contracts in [`src/TreasuryVault.sol`](./src/TreasuryVault.sol) so you can reproduce all three outcomes locally in under 60 seconds:

| Candidate Contract | Bug / Scenario | `guardefi storage` | `guardefi check` |
| :--- | :--- | :---: | :---: |
| `TreasuryVaultV2SlotCollision` | Inserts `protocolFeeBps` at slot `0` (Audius-class slot shift) | **`NO_SHIP`** (exit `1`) | **`NO_SHIP`** (exit `1`) |
| `TreasuryVaultV2UnguardedUpgrade` | Preserves slots `0..3` cleanly, drops `_authorizeUpgrade` check (Wormhole-class) | `SHIP` (`0` collisions) | **`NO_SHIP`** (exit `1` in `~1s`) |
| `TreasuryVaultV2` | Appends slot `4`, preserves `_authorizeUpgrade`, proves 10 differential properties | `SHIP` (`0` collisions) | **`REVIEW`** (`0` violations, exit `3`) |

> **Why `REVIEW` instead of `SHIP` on artifact-only runs?** Without live proxy/constructor deployment bindings attached, GuardeFi refuses to overclaim unrestricted `SHIP`—returning `REVIEW` (exit `3`) with `0` failed properties so CI pipelines know every code-level check passed while on-chain execution bindings remain open.

---

## 60-Second Quickstart

### Prerequisites
- **Node.js** `>= 22.12.0`
- **Foundry** (`forge`, `cast`) — [getfoundry.sh](https://getfoundry.sh/)
- **Halmos** (for symbolic checks) — `pip install halmos` (or run `--fast` for instant artifact-only checks without Halmos)

### 1. Install `@guardefi/cli`

```sh
npm install -g @guardefi/cli
guardefi --version
```

### 2. Catch an Audius-Class Proxy Storage Slot Collision (`NO_SHIP`)

```sh
guardefi storage . TreasuryVaultV1 TreasuryVaultV2SlotCollision --pretty
```

```text
GuardeFi Storage Upgrade Diff  [NO_SHIP]  TreasuryVaultV1 -> TreasuryVaultV2SlotCollision
  Slots: 4 -> 5  ·  Collisions: 6

  [COLLISION] slot  0     Slot 0 (offset 0) changed type from `guardianOwner: address` (20B) to `protocolFeeBps: uint256` (32B).
  [COLLISION] slot  0+20B  Variable `paused` moved from slot 0 (offset 20) to slot 1 (offset 20).
  [COLLISION] slot  1     Slot 1 (offset 0) changed type from `totalAssets: uint256` (32B) to `guardianOwner: address` (20B).
```

### 3. Catch a Dropped UUPS `_authorizeUpgrade` Guard That Passes Storage Checks (`NO_SHIP`)

First, observe that static storage comparison passes `TreasuryVaultV2UnguardedUpgrade` cleanly (`0` collisions):

```sh
guardefi storage . TreasuryVaultV1 TreasuryVaultV2UnguardedUpgrade --pretty
# -> GuardeFi Storage Upgrade Diff  [SHIP]  Slots: 4 -> 5  ·  Collisions: 0
```

Now run `guardefi check` (zero configuration or spec files required):

```sh
guardefi check . TreasuryVaultV2UnguardedUpgrade TreasuryVaultV1 --pretty
```

```text
GuardeFi Check  [NO_SHIP]  TreasuryVaultV1 -> TreasuryVaultV2UnguardedUpgrade  1.29s

Upgrade Surface & Layout
  [PASS] state-transition — Added read-only entrypoint protocolFeeBps() (view).
  [FAIL] restriction — Weakened access restriction: TreasuryVaultV2UnguardedUpgrade accepts a call rejected by TreasuryVaultV1.

Summary
  Passed: 1  Bounded: 0  Review: 0  Failed: 1
```

### 4. Verify the Remediated Safe V2 Upgrade (10 Differential Symbolic Properties + ISL)

```sh
# Spec-free differential symbolic verification (Halmos):
guardefi check . TreasuryVaultV2 TreasuryVaultV1 --pretty

# Or verify explicit Intent Specification Language (ISL) invariants + exit liveness:
guardefi check . TreasuryVaultV2 TreasuryVaultV1 --isl templates/vault-constitution.isl --pretty
```

```text
Differential Upgrade Properties
  [PASS] layout — status: proven
  [PASS] opcodes — status: proven
  [PASS] guards — status: proven
  [PASS] mutations — status: proven
  [PASS] values — status: proven
  [PASS] capabilities — status: proven
  [PASS] upgrade — status: proven
  [PASS] init — status: proven
  [PASS] reentrancy — status: proven
  [PASS] context — status: proven

Summary
  Passed: 13  Bounded: 0  Review: 0  Failed: 0
```

---

## Drop-In GitHub Action for Foundry Pull Requests

Copy [`.github/workflows/guardefi-upgrade-gate.yml`](./.github/workflows/guardefi-upgrade-gate.yml) into your Foundry repository and replace `TreasuryVaultV1` / `TreasuryVaultV2` with your baseline and candidate contract names.

Exit code semantics for CI gating:
- `0` — `SHIP` (all properties proven)
- `3` — `REVIEW` (`0` violations found; open deployment-time or bounded obligations)
- `1` — `NO_SHIP` (concrete storage collision, weakened restriction, or symbolic counterexample — **fail PR**)
- `2` — Input, build, or runtime error (**fail PR**)

---

## Starter ISL Policy Templates (`templates/`)

Use `--isl <file>` to verify domain-specific invariants alongside upgrade checks:

| Template | Guarantees Checked |
| :--- | :--- |
| [`templates/vault-constitution.isl`](./templates/vault-constitution.isl) | Vault `decimals == 6` preservation, inductive state transitions, and `withdraw` exit liveness |
| [`templates/erc20-supply-cap.isl`](./templates/erc20-supply-cap.isl) | Token `decimals == 18` and hard `totalSupply` ceiling |
| [`templates/erc20-transfer-behavior.isl`](./templates/erc20-transfer-behavior.isl) | Single-transaction `transfer` balance conservation & pre/post state conditions |
| [`templates/erc4626-vault-bounds.isl`](./templates/erc4626-vault-bounds.isl) | ERC-4626 share `decimals`, `managementFeeBps <= 200`, and `paused == false` |
| [`templates/timelock-governance.isl`](./templates/timelock-governance.isl) | OpenZeppelin `TimelockController` `getMinDelay >= 86400` (24h governance floor) |
| [`templates/lending-oracle-bounds.isl`](./templates/lending-oracle-bounds.isl) | Lending oracle staleness ceiling, TWAP deviation clamp, and `insolventDebt == 0` |

---

## License

Apache-2.0 — see [LICENSE](./LICENSE).
