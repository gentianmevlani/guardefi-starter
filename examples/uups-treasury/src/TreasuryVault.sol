// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.28;

abstract contract ERC1967UUPSBase {
    bytes32 internal constant IMPLEMENTATION_SLOT =
        0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    event Upgraded(address indexed implementation);

    function proxiableUUID() external pure virtual returns (bytes32) {
        return IMPLEMENTATION_SLOT;
    }

    function _setImplementation(address newImplementation) internal {
        require(newImplementation != address(0), "zero implementation");
        bytes32 slot = IMPLEMENTATION_SLOT;
        assembly {
            sstore(slot, newImplementation)
        }
        emit Upgraded(newImplementation);
    }
}

/// @notice Baseline V1 UUPS upgradeable treasury vault.
contract TreasuryVaultV1 is ERC1967UUPSBase {
    address public guardianOwner;     // slot 0
    bool public paused;               // slot 0 (packed)
    uint256 public totalAssets;       // slot 1
    uint256 public withdrawalCap;     // slot 2
    mapping(address => uint256) public balances; // slot 3

    function decimals() external pure returns (uint8) {
        return 6;
    }

    function deposit(uint256 amount) external {
        require(!paused, "paused");
        balances[msg.sender] += amount;
        totalAssets += amount;
    }

    function withdraw(uint256 amount) external {
        require(!paused, "paused");
        require(amount <= withdrawalCap, "exceeds cap");
        require(balances[msg.sender] >= amount, "insufficient");
        balances[msg.sender] -= amount;
        totalAssets -= amount;
    }

    function setWithdrawalCap(uint256 newCap) external {
        require(msg.sender == guardianOwner, "only guardian");
        require(newCap <= 1_000_000, "cap ceiling");
        withdrawalCap = newCap;
    }

    function upgradeTo(address newImplementation) external {
        _authorizeUpgrade(newImplementation);
        _setImplementation(newImplementation);
    }

    function _authorizeUpgrade(address) internal view virtual {
        require(msg.sender == guardianOwner, "unauthorized upgrade");
    }
}

/// @notice SAFE V2 UPGRADE: preserves slots 0..3, appends slot 4, keeps upgrade guard & cap ceiling.
contract TreasuryVaultV2 is ERC1967UUPSBase {
    address public guardianOwner;     // slot 0
    bool public paused;               // slot 0 (packed)
    uint256 public totalAssets;       // slot 1
    uint256 public withdrawalCap;     // slot 2
    mapping(address => uint256) public balances; // slot 3
    uint256 public protocolFeeBps;    // slot 4 (safely appended)

    function decimals() external pure returns (uint8) {
        return 6;
    }

    function vaultVersion() external pure returns (uint256) {
        return 2;
    }

    function deposit(uint256 amount) external {
        require(!paused, "paused");
        balances[msg.sender] += amount;
        totalAssets += amount;
    }

    function withdraw(uint256 amount) external {
        require(!paused, "paused");
        require(amount <= withdrawalCap, "exceeds cap");
        require(balances[msg.sender] >= amount, "insufficient");
        balances[msg.sender] -= amount;
        totalAssets -= amount;
    }

    function setWithdrawalCap(uint256 newCap) external {
        require(msg.sender == guardianOwner, "only guardian");
        require(newCap <= 1_000_000, "cap ceiling");
        withdrawalCap = newCap;
    }

    function setProtocolFeeBps(uint256 newFeeBps) external {
        require(msg.sender == guardianOwner, "only guardian");
        require(newFeeBps <= 500, "max 5%");
        protocolFeeBps = newFeeBps;
    }

    function upgradeTo(address newImplementation) external {
        _authorizeUpgrade(newImplementation);
        _setImplementation(newImplementation);
    }

    function _authorizeUpgrade(address) internal view virtual {
        require(msg.sender == guardianOwner, "unauthorized upgrade");
    }
}

/// @notice DEFECT #1 (Audius-class): Prepends `protocolFeeBps` at slot 0, colliding with `guardianOwner`.
contract TreasuryVaultV2SlotCollision is ERC1967UUPSBase {
    uint256 public protocolFeeBps;    // BUG: inserted at slot 0, shifting guardianOwner to slot 1!
    address public guardianOwner;
    bool public paused;
    uint256 public totalAssets;
    uint256 public withdrawalCap;
    mapping(address => uint256) public balances;

    function decimals() external pure returns (uint8) {
        return 6;
    }

    function upgradeTo(address newImplementation) external {
        _authorizeUpgrade(newImplementation);
        _setImplementation(newImplementation);
    }

    function _authorizeUpgrade(address) internal view virtual {
        require(msg.sender == guardianOwner, "unauthorized upgrade");
    }
}

/// @notice DEFECT #2 (Wormhole-class): Storage layout matches V1 100%, but `_authorizeUpgrade` guard is dropped.
contract TreasuryVaultV2UnguardedUpgrade is ERC1967UUPSBase {
    address public guardianOwner;     // slot 0 (layout-compatible!)
    bool public paused;               // slot 0 (packed)
    uint256 public totalAssets;       // slot 1
    uint256 public withdrawalCap;     // slot 2
    mapping(address => uint256) public balances; // slot 3
    uint256 public protocolFeeBps;    // slot 4 (safely appended!)

    function decimals() external pure returns (uint8) {
        return 6;
    }

    function deposit(uint256 amount) external {
        require(!paused, "paused");
        balances[msg.sender] += amount;
        totalAssets += amount;
    }

    function withdraw(uint256 amount) external {
        require(!paused, "paused");
        require(amount <= withdrawalCap, "exceeds cap");
        require(balances[msg.sender] >= amount, "insufficient");
        balances[msg.sender] -= amount;
        totalAssets -= amount;
    }

    function setWithdrawalCap(uint256 newCap) external {
        require(msg.sender == guardianOwner, "only guardian");
        require(newCap <= 1_000_000, "cap ceiling");
        withdrawalCap = newCap;
    }

    function upgradeTo(address newImplementation) external {
        _authorizeUpgrade(newImplementation);
        _setImplementation(newImplementation);
    }

    function _authorizeUpgrade(address) internal view virtual {
        // BUG: Storage layout passes every static slot check, but anyone can now hijack the proxy!
    }
}
