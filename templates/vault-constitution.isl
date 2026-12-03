// Auto-discovered ISL constitution for TreasuryVault upgrades
domain TreasuryVault {
  version: "1.0.0"
  entity State {
    decimals: Int
    invariants {
      - decimals == 6
    }
  }
}
