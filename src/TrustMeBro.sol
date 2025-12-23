//SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

// Custom Errors
error TransferToZeroAddress();
error TransferFromZeroAddress();
error InsufficientBalance();
error ApproveToZeroAddress();
error InsufficientAllowance();
error NotTheOwner();
error ContractPaused();
error AlreadyClaimedFaucet();
error FaucetWouldExceedCap();
error CapMustBeGreaterOrEqualInitialSupply();
error NewOwnerIsZeroAddress();

contract TrustMeBro is IERC20 {
    //Meta data of the token
    string public constant name = "TrustMeBro";
    string public constant symbol = "TMB";
    uint8 public constant decimals = 18; // Always 18
    uint256 private immutable _cap; //Maximum total supply

    //private State variables
    uint256 private _totalSupply;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;

    // control variables
    address private _owner;
    bool private _paused;

    //Faucet-related state variables
    uint256 public constant _faucetAmount = 10 * 10 ** decimals;
    mapping(address => bool) private _hasClaimedFaucet;

    //Events to log to blockchain
    event FaucetClaimed(address indexed claimer, uint256 amount);
    event Paused(address indexed account);
    event Unpaused(address indexed account);
    event OwnershipTransferred(
        address indexed previousOwner,
        address indexed newOwner
    );

    //Modifiers
    modifier onlyOwner() {
        if (msg.sender != _owner) revert NotTheOwner();
        _;
    }

    modifier whenNotPaused() {
        if (_paused) revert ContractPaused();
        _;
    }

    //Constructor
    constructor(uint256 _initialSupply, uint256 _capSupply) {
        if (_capSupply < _initialSupply)
            revert CapMustBeGreaterOrEqualInitialSupply();

        _owner = msg.sender;
        _cap = _capSupply * 10 ** decimals;
        _totalSupply = _initialSupply * 10 ** decimals;
        _balances[msg.sender] = _totalSupply;
        _paused = false; // we start with unpaused

        emit Transfer(address(0), msg.sender, _totalSupply);
    }

    //Returns the total token supply
    function totalSupply() external view override returns (uint256) {
        return _totalSupply;
    }

    //Returns the balance of an account
    function balanceOf(
        address _account
    ) external view override returns (uint256) {
        return _balances[_account];
    }

    // Transfer tokens from caller to another address
    function transfer(
        address _to,
        uint256 _amount
    ) external override whenNotPaused returns (bool) {
        if (_to == address(0)) revert TransferToZeroAddress();
        if (_balances[msg.sender] < _amount) revert InsufficientBalance();

        _balances[msg.sender] -= _amount;
        _balances[_to] += _amount;

        emit Transfer(msg.sender, _to, _amount);
        return true;
    }

    // Returns the amount of tokens that spender can spend on behalf of owner
    function allowance(
        address owner_,
        address _spender
    ) external view override returns (uint256) {
        return _allowances[owner_][_spender];
    }

    // Approve spender to spend tokens on behalf of caller
    function approve(
        address _spender,
        uint256 _amount
    ) external override whenNotPaused returns (bool) {
        if (_spender == address(0)) revert ApproveToZeroAddress();

        _allowances[msg.sender][_spender] = _amount;

        emit Approval(msg.sender, _spender, _amount);
        return true;
    }

    // Transfer tokens from one address to another using allowance
    function transferFrom(
        address _from,
        address _to,
        uint256 _amount
    ) external override whenNotPaused returns (bool) {
        if (_from == address(0)) revert TransferFromZeroAddress();
        if (_to == address(0)) revert TransferToZeroAddress();
        if (_balances[_from] < _amount) revert InsufficientBalance();
        if (_allowances[_from][msg.sender] < _amount)
            revert InsufficientAllowance();

        _allowances[_from][msg.sender] -= _amount;
        _balances[_from] -= _amount;
        _balances[_to] += _amount;

        emit Transfer(_from, _to, _amount);
        return true;
    }

    // ========== Faucet Functions ==========

    /**
     * @notice Allows users to claim 10 free tokens once per address
     * @return success Boolean indicating whether the claim was successful
     */

    function claimFaucet() external whenNotPaused returns (bool success) {
        //checking if the user has already claimed
        if (_hasClaimedFaucet[msg.sender]) revert AlreadyClaimedFaucet();

        //checking if minting would exceed the cap
        if (_totalSupply + _faucetAmount > _cap) revert FaucetWouldExceedCap();

        //Mark user as claimed First to prevent re-claiming
        _hasClaimedFaucet[msg.sender] = true;

        //minting tokens to user
        _totalSupply += _faucetAmount;
        _balances[msg.sender] += _faucetAmount;

        //Emit evets
        emit FaucetClaimed(msg.sender, _faucetAmount);
        emit Transfer(address(0), msg.sender, _faucetAmount);
        return true;
    }

    /**
     * @notice Checks if an address has already claimed from the faucet
     * @param _account The address to check
     * @return Whether the address has claimed
     */
    function hasClaimedFaucet(address _account) external view returns (bool) {
        return _hasClaimedFaucet[_account];
    }

    // ========== Owner Functions ==========
    /**
     * @notice Pauses the contract
     */
    function pause() external onlyOwner {
        _paused = true;
        emit Paused(msg.sender);
    }

    /**
     * @notice Unpauses the contract
     */
    function unpause() external onlyOwner {
        _paused = false;
        emit Unpaused(msg.sender);
    }

    /**
     * @notice Transfers ownership to a new address
     */
    function transferOwnership(address _newOwner) external onlyOwner {
        if (_newOwner == address(0)) revert NewOwnerIsZeroAddress();
        address oldOwner = _owner;
        _owner = _newOwner;
        emit OwnershipTransferred(oldOwner, _newOwner);
    }

    // ========== View Functions ==========
    /**
     * @notice Returns the cap
     */
    function cap() external view returns (uint256) {
        return _cap;
    }

    /**
     * @notice Returns the owner
     */
    function owner() external view returns (address) {
        return _owner;
    }

    /**
     * @notice Checks if contract is paused
     */
    function paused() external view returns (bool) {
        return _paused;
    }
}
