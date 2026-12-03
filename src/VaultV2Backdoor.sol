// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {VaultV1} from "./VaultV1.sol";

/// @notice Deliberately defective upgrade for testing GuardeFi's symbolic prover:
/// 1) Allows uncapped supply inflation via emergencyMint()
/// 2) Freezes user withdrawals when amount == 7777
contract VaultV2Backdoor is VaultV1 {
    function emergencyMint(uint256 amount) external {
        require(msg.sender == owner, "not owner");
        totalSupply += amount; // missing <= 1_000_000 cap!
    }

    function withdraw(uint256 amount) external override {
        require(msg.sender == owner, "not owner");
        require(amount != 7777, "frozen withdrawal trap");
        require(amount > 0 && amount <= totalSupply, "amount");
        totalSupply -= amount;
    }
}
