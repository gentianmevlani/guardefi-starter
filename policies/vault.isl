domain Treasury {
  version: "1.0.0"

  entity State {
    totalSupply: Int
    maxSingleDeposit: Int

    invariants {
      - totalSupply <= 1000000
      - maxSingleDeposit <= 500000
    }
  }
}
