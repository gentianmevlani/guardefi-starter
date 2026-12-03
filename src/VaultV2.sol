// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {VaultV1} from "./VaultV1.sol";

/// @notice Safe upgrade: preserves storage layout, tightens deposit cap, keeps withdrawals live.
contract VaultV2 is VaultV1 {
    function setMaxDeposit(uint256 nextCap) external override {
        require(msg.sender == owner, "not owner");
        require(nextCap <= 250000, "tighter cap");
        maxSingleDeposit = nextCap;
    }

    function version() external pure returns (uint256) {
        return 2;
    }
}
