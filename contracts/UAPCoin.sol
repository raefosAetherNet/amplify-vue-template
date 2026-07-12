// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";

/**
 * @title UAPCoin
 * @dev Token contract for UAP/NHI Expert Network
 * Daily coin drops, staking rewards, and activity-based token economy
 */
contract UAPCoin is ERC20, ERC20Burnable, Ownable, ERC20Permit {
    
    // Daily distribution amount (1.0 UAPC = 1e18 wei)
    uint256 public constant DAILY_DROP_AMOUNT = 1e18;
    
    // Maximum supply cap
    uint256 public constant MAX_SUPPLY = 1_000_000_000e18; // 1 billion tokens
    
    // Track last distribution time per user
    mapping(address => uint256) public lastDailyDrop;
    
    // Track staked amounts
    mapping(address => uint256) public stakedBalance;
    
    // Staking rewards rate (10% APY = 100 basis points)
    uint256 public stakingRewardRate = 100; // basis points
    
    // Track last staking reward claim
    mapping(address => uint256) public lastRewardClaim;
    
    // Activity cost registry
    mapping(bytes32 => uint256) public activityCosts;
    
    // Events
    event DailyDropClaimed(address indexed user, uint256 amount, uint256 timestamp);
    event TokensStaked(address indexed user, uint256 amount);
    event TokensUnstaked(address indexed user, uint256 amount);
    event RewardsClaimed(address indexed user, uint256 amount);
    event ActivityCostUpdated(bytes32 indexed activityId, uint256 newCost);
    
    constructor() ERC20("UAP Coin", "UAPC") ERC20Permit("UAP Coin") Ownable(msg.sender) {
        // Initialize activity costs
        activityCosts[keccak256("POST_TEXT")] = 0.1e18;
        activityCosts[keccak256("POST_MEDIA")] = 0.5e18;
        activityCosts[keccak256("VOTE_VERIFY")] = 0.05e18;
        activityCosts[keccak256("CREATE_DISCUSSION")] = 0.2e18;
        activityCosts[keccak256("BOOST_ENTRY")] = 1.0e18;
        activityCosts[keccak256("HOST_MEDIA")] = 0.1e18; // per month
    }
    
    /**
     * @dev Claim daily coin drop (1.0 UAPC per day per active user)
     * Can only be claimed once per 24 hours
     */
    function claimDailyDrop() external {
        require(totalSupply() < MAX_SUPPLY, "Max supply reached");
        require(
            block.timestamp >= lastDailyDrop[msg.sender] + 1 days,
            "Daily drop already claimed"
        );
        
        lastDailyDrop[msg.sender] = block.timestamp;
        
        // Mint tokens to user
        _mint(msg.sender, DAILY_DROP_AMOUNT);
        
        emit DailyDropClaimed(msg.sender, DAILY_DROP_AMOUNT, block.timestamp);
    }
    
    /**
     * @dev Stake tokens to earn rewards and increase reputation
     * @param amount Amount of tokens to stake
     */
    function stake(uint256 amount) external {
        require(amount > 0, "Stake amount must be > 0");
        require(balanceOf(msg.sender) >= amount, "Insufficient balance");
        
        // Transfer tokens from user to contract
        _transfer(msg.sender, address(this), amount);
        
        // Update staked balance
        stakedBalance[msg.sender] += amount;
        
        emit TokensStaked(msg.sender, amount);
    }
    
    /**
     * @dev Unstake tokens and claim accrued rewards
     * @param amount Amount of tokens to unstake
     */
    function unstake(uint256 amount) external {
        require(amount > 0, "Unstake amount must be > 0");
        require(stakedBalance[msg.sender] >= amount, "Insufficient staked balance");
        
        // Calculate and claim rewards
        _claimRewards(msg.sender);
        
        // Update staked balance
        stakedBalance[msg.sender] -= amount;
        
        // Transfer tokens back to user
        _transfer(address(this), msg.sender, amount);
        
        emit TokensUnstaked(msg.sender, amount);
    }
    
    /**
     * @dev Claim staking rewards (10% APY on staked tokens)
     */
    function claimRewards() external {
        _claimRewards(msg.sender);
    }
    
    /**
     * @dev Internal function to calculate and claim staking rewards
     * @param user Address of the user claiming rewards
     */
    function _claimRewards(address user) internal {
        uint256 stakedAmount = stakedBalance[user];
        require(stakedAmount > 0, "No staked tokens");
        
        uint256 lastClaim = lastRewardClaim[user];
        uint256 timeSinceLastClaim = block.timestamp - lastClaim;
        
        // Calculate reward: (stakedAmount * stakingRewardRate / 10000) * (timeSinceLastClaim / 365 days)
        uint256 reward = (stakedAmount * stakingRewardRate / 10000) * timeSinceLastClaim / 365 days;
        
        if (reward > 0 && totalSupply() + reward <= MAX_SUPPLY) {
            lastRewardClaim[user] = block.timestamp;
            _mint(user, reward);
            emit RewardsClaimed(user, reward);
        }
    }
    
    /**
     * @dev Deduct tokens for activity and burn a small percentage
     * @param user Address performing the activity
     * @param activityId Identifier of the activity
     * @param burnPercentage Percentage of cost to burn (basis points)
     * @return cost The total cost of the activity
     */
    function deductActivityCost(
        address user,
        bytes32 activityId,
        uint256 burnPercentage
    ) external onlyOwner returns (uint256 cost) {
        cost = activityCosts[activityId];
        require(cost > 0, "Activity not found");
        require(balanceOf(user) >= cost, "Insufficient balance for activity");
        
        // Calculate burn amount
        uint256 burnAmount = (cost * burnPercentage) / 10000;
        uint256 remainingAmount = cost - burnAmount;
        
        // Burn the burn amount
        if (burnAmount > 0) {
            _burn(user, burnAmount);
        }
        
        // Transfer remaining to contract treasury
        if (remainingAmount > 0) {
            _transfer(user, address(this), remainingAmount);
        }
        
        return cost;
    }
    
    /**
     * @dev Update activity cost (owner only)
     * @param activityId Identifier of the activity
     * @param newCost New cost in wei
     */
    function setActivityCost(bytes32 activityId, uint256 newCost) external onlyOwner {
        activityCosts[activityId] = newCost;
        emit ActivityCostUpdated(activityId, newCost);
    }
    
    /**
     * @dev Update staking reward rate (owner only)
     * @param newRate New rate in basis points (e.g., 100 = 1%)
     */
    function setStakingRewardRate(uint256 newRate) external onlyOwner {
        require(newRate <= 10000, "Rate cannot exceed 100%");
        stakingRewardRate = newRate;
    }
    
    /**
     * @dev Get activity cost
     * @param activityId Identifier of the activity
     * @return cost Cost in wei
     */
    function getActivityCost(bytes32 activityId) external view returns (uint256) {
        return activityCosts[activityId];
    }
    
    /**
     * @dev Get user's staking info
     * @param user Address of the user
     * @return staked Amount staked
     * @return accruedRewards Accrued rewards since last claim
     */
    function getStakingInfo(address user) external view returns (uint256 staked, uint256 accruedRewards) {
        staked = stakedBalance[user];
        
        if (staked > 0) {
            uint256 timeSinceLastClaim = block.timestamp - lastRewardClaim[user];
            accruedRewards = (staked * stakingRewardRate / 10000) * timeSinceLastClaim / 365 days;
        }
    }
}
