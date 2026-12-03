// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title DOllTT — BEP20 Token on BNB Chain
/// @notice Self-contained ERC20 implementation (no external imports).
///         Fixed supply: 45,000,000,000 tokens, 18 decimals, all minted to the deployer.
/// @dev This is the EXACT source compiled and deployed via Remix on 2026-10-07
///      (replaced the OpenZeppelin-based DOllTT.sol because OZ imports would not
///      download over the user's weak mobile network). Keep for BscScan
///      contract-source verification after deployment.
contract DOllTT {
    string public name = "DOllTT";
    string public symbol = "DOLTT";
    uint8 public decimals = 18;
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    constructor() {
        totalSupply = 45000000000 * 10 ** 18;
        balanceOf[msg.sender] = totalSupply;
        emit Transfer(address(0), msg.sender, totalSupply);
    }
    function transfer(address to, uint256 value) public returns (bool) {
        require(balanceOf[msg.sender] >= value, "Insufficient");
        balanceOf[msg.sender] -= value;
        balanceOf[to] += value;
        emit Transfer(msg.sender, to, value);
        return true;
    }
    function approve(address spender, uint256 value) public returns (bool) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }
    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        require(balanceOf[from] >= value, "Insufficient");
        require(allowance[from][msg.sender] >= value, "No allowance");
        balanceOf[from] -= value;
        balanceOf[to] += value;
        allowance[from][msg.sender] -= value;
        emit Transfer(from, to, value);
        return true;
    }
}
