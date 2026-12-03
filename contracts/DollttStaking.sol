// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title DOllTT Staking
/// @notice Stake DOLTT, earn DOLTT rewards at a fixed 20% APY.
//// Rewards are paid from a fixed pool funded by the owner.
/// @dev Self-contained (no imports) so it deploys cleanly from Remix on mobile.
///      Token: DOllTT (DOLTT) 0x2Cc111c75101dA05c010287612CFfdBa1f874F7b on BSC mainnet.

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

contract DollttStaking {
    IERC20 public immutable stakingToken;
    address public owner;

    uint256 public constant APY = 20;          // 20% per year
    uint256 public constant YEAR = 365 days;

    uint256 public totalStaked;
    mapping(address => uint256) public stakedBalance;
    mapping(address => uint256) public rewardDebt;  // checkpointed rewards
    mapping(address => uint256) public lastUpdate;  // last checkpoint time

    uint256 private _locked;

    event Staked(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);
    event RewardClaimed(address indexed user, uint256 amount);
    event RewardsFunded(uint256 amount);
    event OwnershipTransferred(address indexed newOwner);

    modifier nonReentrant() {
        require(_locked == 0, "reentrant call");
        _locked = 1;
        _;
        _locked = 0;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    /// @dev DOLTT address is hard-coded: no constructor params to fill in Remix.
    constructor() {
        stakingToken = IERC20(0x2Cc111c75101dA05c010287612CFfdBa1f874F7b);
        owner = msg.sender;
    }

    /// @notice Pending rewards for a user (view function).
    function earned(address user) public view returns (uint256) {
        uint256 staked = stakedBalance[user];
        if (staked == 0) return 0;
        uint256 elapsed = block.timestamp - lastUpdate[user];
        uint256 accrued = (staked * APY * elapsed) / (100 * YEAR);
        return rewardDebt[user] + accrued;
    }

    /// @notice DOLTT currently available in the reward pool (view function).
    function rewardPool() public view returns (uint256) {
        uint256 bal = stakingToken.balanceOf(address(this));
        return bal > totalStaked ? bal - totalStaked : 0;
    }

    function _checkpoint(address user) internal {
        rewardDebt[user] = earned(user);
        lastUpdate[user] = block.timestamp;
    }

    function _payout(address user) internal {
        uint256 reward = rewardDebt[user];
        if (reward == 0) return;
        uint256 pool = rewardPool();
        if (reward > pool) reward = pool; // never pay beyond the funded pool
        if (reward == 0) return;
        rewardDebt[user] = 0;
        require(stakingToken.transfer(user, reward), "reward transfer failed");
        emit RewardClaimed(user, reward);
    }

    function _withdrawFrom(address user, uint256 amount) internal {
        stakedBalance[user] -= amount;
        totalStaked -= amount;
        require(stakingToken.transfer(user, amount), "withdraw transfer failed");
        emit Withdrawn(user, amount);
    }

    /// @notice Stake DOLTT. Approve this contract first via the DOLTT token contract.
    function stake(uint256 amount) external nonReentrant {
        require(amount > 0, "zero amount");
        _checkpoint(msg.sender);
        require(
            stakingToken.transferFrom(msg.sender, address(this), amount),
            "stake transfer failed"
        );
        stakedBalance[msg.sender] += amount;
        totalStaked += amount;
        emit Staked(msg.sender, amount);
    }

    /// @notice Withdraw staked DOLTT (rewards stay claimable separately).
    function withdraw(uint256 amount) external nonReentrant {
        require(amount > 0 && amount <= stakedBalance[msg.sender], "bad amount");
        _checkpoint(msg.sender);
        _withdrawFrom(msg.sender, amount);
    }

    /// @notice Claim accumulated DOLTT rewards.
    function claimRewards() external nonReentrant {
        _checkpoint(msg.sender);
        _payout(msg.sender);
    }

    /// @notice Withdraw everything and claim rewards in one transaction.
    function exit() external nonReentrant {
        _checkpoint(msg.sender);
        _payout(msg.sender);
        uint256 bal = stakedBalance[msg.sender];
        if (bal > 0) _withdrawFrom(msg.sender, bal);
    }

    /// @notice Owner funds the reward pool. Approve this contract first, then call.
    function fundRewards(uint256 amount) external onlyOwner nonReentrant {
        require(amount > 0, "zero amount");
        require(
            stakingToken.transferFrom(msg.sender, address(this), amount),
            "fund transfer failed"
        );
        emit RewardsFunded(amount);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "zero address");
        owner = newOwner;
        emit OwnershipTransferred(newOwner);
    }
}
