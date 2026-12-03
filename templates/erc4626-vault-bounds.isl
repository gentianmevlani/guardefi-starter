// Reusable ISL template: ERC-4626 vault decimals & fee ceiling
// Usage: guardefi check . VaultV2 VaultV1 --isl templates/erc4626-vault-bounds.isl
domain VaultBounds {
  version: "1.0.0"
  entity State {
    decimals: Int
    managementFeeBps: Int
    paused: Boolean
    invariants {
      - decimals == 6
      - managementFeeBps <= 200
      - paused == false
    }
  }
}
