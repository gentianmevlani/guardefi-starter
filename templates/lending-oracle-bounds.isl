// Reusable ISL template: Lending market TWAP / oracle staleness & solvency floor
// Usage: guardefi check . LendingMarketV2 LendingMarketV1 --isl templates/lending-oracle-bounds.isl
domain LendingOracle {
  version: "1.0.0"
  entity State {
    oracleMaxAgeSeconds: Int
    spotDeviationExceeded: Boolean
    insolventDebt: Int
    invariants {
      - oracleMaxAgeSeconds <= 3600
      - spotDeviationExceeded == false
      - insolventDebt == 0
    }
  }
}
