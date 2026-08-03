// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MyToken {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    error ZeroAddress();
    error InsufficientBalance(address owner, uint256 available, uint256 required);
    error InsufficientAllowance(address spender, uint256 available, uint256 required);

    string private name_;
    string private symbol_;
    uint8 private decimals_;
    uint256 private totalSupply_;

    mapping(address => uint256) private balances;
    mapping(address => mapping(address => uint256)) private allowances;

    constructor(string memory nameInput, string memory symbolInput, uint8 decimalsInput, uint256 initialSupply_) {
        name_ = nameInput;
        symbol_ = symbolInput;
        decimals_ = decimalsInput;
        totalSupply_ = initialSupply_;
        balances[msg.sender] = initialSupply_;
        emit Transfer(address(0), msg.sender, initialSupply_);
    }

    function name() public view returns (string memory) {
        return name_;
    }

    function symbol() public view returns (string memory) {
        return symbol_;
    }

    function decimals() public view returns (uint8) {
        return decimals_;
    }

    function totalSupply() public view returns (uint256) {
        return totalSupply_;
    }

    function balanceOf(address account) public view returns (uint256) {
        return balances[account];
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return allowances[owner][spender];
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        if (to == address(0)) revert ZeroAddress();

        uint256 senderBalance = balances[msg.sender];
        if (amount > senderBalance) revert InsufficientBalance(msg.sender, senderBalance, amount);

        balances[msg.sender] = senderBalance - amount;
        balances[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        if (spender == address(0)) revert ZeroAddress();

        allowances[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        if (from == address(0) || to == address(0)) revert ZeroAddress();

        uint256 senderBalance = balances[from];
        if (amount > senderBalance) revert InsufficientBalance(from, senderBalance, amount);

        uint256 currentAllowance = allowances[from][msg.sender];
        if (amount > currentAllowance) revert InsufficientAllowance(msg.sender, currentAllowance, amount);

        balances[from] = senderBalance - amount;
        balances[to] += amount;

        if (currentAllowance != type(uint256).max) {
            allowances[from][msg.sender] = currentAllowance - amount;
            emit Approval(from, msg.sender, currentAllowance - amount);
        }

        emit Transfer(from, to, amount);
        return true;
    }
}