// Reusable ISL template: ERC-20 token decimals & supply ceiling
// Usage: guardefi check . MyTokenV2 MyTokenV1 --isl templates/erc20-supply-cap.isl
domain TokenSupply {
  version: "1.0.0"
  entity State {
    decimals: Int
    totalSupply: Int
    invariants {
      - decimals == 18
      - totalSupply <= 1000000000000000
    }
  }
}
