// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "../src/IHTLC.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title InteractHTLC
 * @notice Minimal HTLC interaction script
 */

contract InteractHTLC is Script {
    //loading from env
    address HTLC_ADDRESS = vm.envAddress("HTLC_ADDRESS");
    address TOKEN_ADDRESS = vm.envAddress("TOKEN_ADDRESS");

    IHTLC public htlc = IHTLC(HTLC_ADDRESS);
    IERC20 public token = IERC20(TOKEN_ADDRESS);

    // ============================================
    // GENERATE SECRET
    // ============================================
    function generateSecret()
        public
        view
        returns (bytes32 secret, bytes32 secretHash)
    {
        secret = keccak256(
            abi.encodePacked(block.timestamp, block.prevrandao, msg.sender)
        );
        secretHash = sha256(abi.encodePacked(secret));

        console.log("SECRET:");
        console.logBytes32(secret);
        console.log("\nSECRET HASH:");
        console.logBytes32(secretHash);
    }

    function hashSecret(bytes32 secret) public pure returns (bytes32) {
        return sha256(abi.encodePacked(secret));
    }

    // ============================================
    // (INITIATOR)
    // ============================================

    function approve(uint256 amount) public {
        vm.broadcast();
        token.approve(HTLC_ADDRESS, amount);
    }

    function initiate(
        address redeemer,
        uint256 timelock,
        uint256 amount,
        bytes32 secretHash
    ) public returns (bytes32 orderId) {
        vm.broadcast();
        htlc.initiate(redeemer, timelock, amount, secretHash);

        orderId = sha256(
            abi.encode(
                block.chainid,
                secretHash,
                msg.sender,
                redeemer,
                timelock,
                amount,
                HTLC_ADDRESS
            )
        );

        console.log("ORDER ID:");
        console.logBytes32(orderId);
    }

    function refund(bytes32 orderId) public {
        vm.broadcast();
        htlc.refund(orderId);
    }

    // ============================================
    // (REDEEMER)
    // ============================================

    function redeem(bytes32 orderId, bytes32 secret) public {
        vm.broadcast();
        htlc.redeem(orderId, abi.encodePacked(secret));
    }

    // ============================================
    // QUERIES
    // ============================================

    function queryOrder(bytes32 orderId) public view {
        (
            address initiator,
            address redeemer,
            uint256 initiatedAt,
            uint256 timelock,
            uint256 amount,
            uint256 fulfilledAt
        ) = htlc.orders(orderId);

        console.log("\nORDER DETAILS:");
        console.log("Initiator:", initiator);
        console.log("Redeemer:", redeemer);
        console.log("Amount:", amount);
        console.log("Initiated at:", initiatedAt);
        console.log("Timelock:", timelock);
        console.log("Expires at:", initiatedAt + timelock);
        console.log("Fulfilled at:", fulfilledAt);
        console.log("Status:", fulfilledAt == 0 ? "ACTIVE" : "FULFILLED");
    }

    function checkBalance(address account) public view returns (uint256) {
        uint256 balance = token.balanceOf(account);
        console.log("Balance:", balance);
        console.log("Formatted:", balance / 1e18, "tokens");
        return balance;
    }

    function checkAllowance(address owner) public view returns (uint256) {
        uint256 allowance = token.allowance(owner, HTLC_ADDRESS);
        console.log("Allowance:", allowance);
        return allowance;
    }

    function computeOrderId(
        bytes32 secretHash,
        address initiator,
        address redeemer,
        uint256 timelock,
        uint256 amount
    ) public view returns (bytes32) {
        bytes32 orderId = sha256(
            abi.encode(
                block.chainid,
                secretHash,
                initiator,
                redeemer,
                timelock,
                amount,
                HTLC_ADDRESS
            )
        );
        console.logBytes32(orderId);
        return orderId;
    }

    // ============================================
    // WORKFLOWS (Parent Functions)
    // ============================================

    /**
     * @notice Complete workflow to initiate an HTLC order
     * @dev Generates secret, approves tokens, and initiates order
     * @param redeemer Address of the redeemer
     * @param timelock Number of blocks before refund is allowed
     * @param amount Amount of tokens to lock
     * @return orderId The order ID
     * @return secret The generated secret (SAVE THIS!)
     */
    function runInitiateOrder(
        address redeemer,
        uint256 timelock,
        uint256 amount
    ) public returns (bytes32 orderId, bytes32 secret) {
        console.log("\n=== INITIATING HTLC ORDER ===\n");

        // Step 1: Generate secret
        console.log("Step 1: Generating secret...");
        bytes32 secretHash;
        (secret, secretHash) = generateSecret();

        // Step 2: Check balance
        console.log("\nStep 2: Checking balance...");
        checkBalance(msg.sender);

        // Step 3: Approve tokens
        console.log("\nStep 3: Approving tokens...");
        approve(amount);

        // Step 4: Initiate order
        console.log("\nStep 4: Initiating order...");
        orderId = initiate(redeemer, timelock, amount, secretHash);

        console.log("\n=== ORDER INITIATED SUCCESSFULLY ===");
        console.log("IMPORTANT: Save the secret below!");
        console.log("SECRET:");
        console.logBytes32(secret);
        console.log("\nORDER ID:");
        console.logBytes32(orderId);
    }

    /**
     * @notice Complete workflow to redeem an HTLC order
     * @param orderId The order ID to redeem
     * @param secret The secret used to create the order
     */

    function runRedeemOrder(bytes32 orderId, bytes32 secret) public {
        console.log("\n=== REDEEMING HTLC ORDER ===\n");

        // Step 1: Query order details
        console.log("Step 1: Checking order details...");
        queryOrder(orderId);

        // Step 2: Check balance before
        console.log("\nStep 2: Balance before redemption:");
        checkBalance(msg.sender);

        // Step 3: Redeem
        console.log("\nStep 3: Redeeming order...");
        redeem(orderId, secret);

        // Step 4: Check balance after
        console.log("\nStep 4: Balance after redemption:");
        checkBalance(msg.sender);

        console.log("\n=== ORDER REDEEMED SUCCESSFULLY ===");
    }

    /**
     * @notice Complete workflow to refund an HTLC order
     * @param orderId The order ID to refund
     */
    function runRefundOrder(bytes32 orderId) public {
        console.log("\n=== REFUNDING HTLC ORDER ===\n");

        // Step 1: Query order details
        console.log("Step 1: Checking order details...");
        queryOrder(orderId);

        // Step 2: Check balance before
        console.log("\nStep 2: Balance before refund:");
        checkBalance(msg.sender);

        // Step 3: Refund
        console.log("\nStep 3: Refunding order...");
        refund(orderId);

        // Step 4: Check balance after
        console.log("\nStep 4: Balance after refund:");
        checkBalance(msg.sender);

        console.log("\n=== ORDER REFUNDED SUCCESSFULLY ===");
    }

    /**
     * @notice Query workflow - Check order status and balances
     * @param orderId The order ID to query
     * @param initiatorAddress Address of the initiator
     * @param redeemerAddress Address of the redeemer
     */
    function runQueryOrder(
        bytes32 orderId,
        address initiatorAddress,
        address redeemerAddress
    ) public view {
        console.log("\n=== QUERYING HTLC ORDER ===\n");

        // Query order
        queryOrder(orderId);

        // Check initiator balance
        console.log("\nInitiator balance:");
        checkBalance(initiatorAddress);

        // Check redeemer balance
        console.log("\nRedeemer balance:");
        checkBalance(redeemerAddress);

        // Check HTLC contract balance
        console.log("\nHTLC contract balance:");
        checkBalance(HTLC_ADDRESS);
    }
}
