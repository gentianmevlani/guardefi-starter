// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract VaultV1 {
    address public owner;
    uint256 public maxSingleDeposit;
    uint256 public totalSupply;

    function deposit(uint256 amount) external {
        require(msg.sender == owner, "not owner");
        require(amount > 0 && amount <= maxSingleDeposit, "single cap");
        require(totalSupply + amount <= 1000000, "supply cap");
        totalSupply += amount;
    }

    function withdraw(uint256 amount) external virtual {
        require(msg.sender == owner, "not owner");
        require(amount > 0 && amount <= totalSupply, "amount");
        totalSupply -= amount;
    }

    function setMaxDeposit(uint256 nextCap) external virtual {
        require(msg.sender == owner, "not owner");
        require(nextCap <= 500000, "cap");
        maxSingleDeposit = nextCap;
    }
}
