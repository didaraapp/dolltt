// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title DOllTT Airdrop — one free claim of 1,000,000 DOLTT per wallet.
/// @dev Self-contained (no imports). DOLTT address hard-coded, no constructor
///      params. Owner funds the contract, users pay their own claim gas.

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

contract DollttAirdrop {
    IERC20 public immutable token;
    address public owner;

    uint256 public constant CLAIM_AMOUNT = 1_000_000 * 1e18; // 1M DOLTT per wallet
    bool public claimingEnabled = true;
    mapping(address => bool) public hasClaimed;
    uint256 public totalClaimed;

    event Claimed(address indexed user, uint256 amount);
    event Funded(uint256 amount);
    event Withdrawn(uint256 amount);
    event ClaimingToggled(bool enabled);

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    constructor() {
        token = IERC20(0x2Cc111c75101dA05c010287612CFfdBa1f874F7b); // DOLTT, BSC mainnet
        owner = msg.sender;
    }

    /// @notice Claim your free 1M DOLTT (one time per wallet).
    function claim() external {
        require(claimingEnabled, "claiming is disabled");
        require(!hasClaimed[msg.sender], "already claimed");
        require(token.balanceOf(address(this)) >= CLAIM_AMOUNT, "airdrop pool empty");
        hasClaimed[msg.sender] = true;
        totalClaimed += 1;
        require(token.transfer(msg.sender, CLAIM_AMOUNT), "transfer failed");
        emit Claimed(msg.sender, CLAIM_AMOUNT);
    }

    /// @notice Owner funds the airdrop pool (approve this contract first).
    function fundAirdrop(uint256 amount) external onlyOwner {
        require(amount > 0, "zero amount");
        require(token.transferFrom(msg.sender, address(this), amount), "fund failed");
        emit Funded(amount);
    }

    /// @notice Owner pauses/resumes claiming.
    function setClaiming(bool enabled) external onlyOwner {
        claimingEnabled = enabled;
        emit ClaimingToggled(enabled);
    }

    /// @notice Owner withdraws unclaimed tokens.
    function withdrawLeftover(uint256 amount) external onlyOwner {
        require(token.transfer(owner, amount), "withdraw failed");
        emit Withdrawn(amount);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "zero address");
        owner = newOwner;
    }
}
