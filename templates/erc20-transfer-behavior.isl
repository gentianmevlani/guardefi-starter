// Reusable ISL template: ERC-20 single-transaction transfer conservation (behavior profile v1)
// Usage: guardefi check . MyTokenV2 MyTokenV1 --isl templates/erc20-transfer-behavior.isl
domain TokenTransfer {
  version: "1.0.0"

  behavior transfer {
    input {
      recipient: Address
      amount: Int
    }
    pre {
      - caller != 0
      - recipient != 0
      - amount <= balanceOf(caller)
    }
    post success {
      - recipient != caller implies balanceOf(caller) == old(balanceOf(caller)) - amount
      - recipient != caller implies balanceOf(recipient) == old(balanceOf(recipient)) + amount
    }
    invariants {
      - recipient != caller implies balanceOf(caller) + balanceOf(recipient) <= totalSupply()
    }
  }
}
