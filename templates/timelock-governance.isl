// Reusable ISL template: OpenZeppelin TimelockController minimum delay floor
// Usage: guardefi check . TimelockV2 TimelockV1 --isl templates/timelock-governance.isl
domain GovernanceTimelock {
  version: "1.0.0"
  entity State {
    getMinDelay: Int
    invariants {
      - getMinDelay >= 86400
    }
  }
}
