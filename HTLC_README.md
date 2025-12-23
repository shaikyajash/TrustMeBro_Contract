# HTLC Interaction Script Guide

Complete guide for interacting with HTLC (Hash Time Lock Contract) smart contracts on Ethereum Sepolia testnet.

## 📋 Table of Contents

- [Setup](#setup)
- [Quick Start](#quick-start)
- [Available Functions](#available-functions)
- [Complete Example](#complete-example)
- [Troubleshooting](#troubleshooting)

---

## 🔧 Setup

### 1. Configure Environment Variables

Add these to your `.env` file:

```bash
# HTLC Contract Address (Ethereum Sepolia)
HTLC_ADDRESS=0x730Be401ef981D199a0560C87DfdDaFd3EC1C493

# Token Address (query from HTLC contract)
TOKEN_ADDRESS=0x...

# RPC URL
RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_API_KEY

# Your accounts
ACCOUNT_1_PRIVATE_KEY=0x...
ACCOUNT_2_PRIVATE_KEY=0x...
```

### 2. Find Token Address

```bash
cast call $HTLC_ADDRESS "token()(address)" --rpc-url $RPC_URL
```

Update `TOKEN_ADDRESS` in `.env` with the result.

### 3. Load Environment

```bash
source .env
```

---

## 🚀 Quick Start

### Complete HTLC Flow (Lock & Redeem)

**Step 1: Lock Tokens (Initiator)**

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "runInitiateOrder(address,uint256,uint256)" \
  REDEEMER_ADDRESS TIMELOCK AMOUNT \
  --rpc-url $RPC_URL \
  --private-key $ACCOUNT_1_PRIVATE_KEY \
  --gas-price 10000000000 \
  --broadcast -vvv
```

**Parameters:**
- `REDEEMER_ADDRESS`: Address that can redeem (must be different from initiator)
- `TIMELOCK`: Blocks until refund allowed (e.g., `100`)
- `AMOUNT`: Token amount (USDC 6 decimals: `5000000` = 5 USDC)

**⚠️ Save the output:**
- `SECRET: 0x...`
- `ORDER_ID: 0x...`

**Step 2: Redeem Tokens (Redeemer)**

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "runRedeemOrder(bytes32,bytes32)" \
  0xORDER_ID 0xSECRET \
  --rpc-url $RPC_URL \
  --private-key $ACCOUNT_2_PRIVATE_KEY \
  --gas-price 20000000000 \
  --broadcast -vvv
```

---

## 📚 Available Functions

### 🔍 Query Functions (No Gas Cost)

#### Check Token Balance

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "checkBalance(address)" YOUR_ADDRESS \
  --rpc-url $RPC_URL
```

#### Check Allowance

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "checkAllowance(address)" YOUR_ADDRESS \
  --rpc-url $RPC_URL
```

#### Generate Secret

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "generateSecret()" \
  --rpc-url $RPC_URL
```

#### Compute Order ID

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "computeOrderId(bytes32,address,address,uint256,uint256)" \
  SECRET_HASH INITIATOR REDEEMER TIMELOCK AMOUNT \
  --rpc-url $RPC_URL
```

#### Query Order Status

```bash
cast call $HTLC_ADDRESS \
  "orders(bytes32)(address,address,uint256,uint256,uint256,uint256)" \
  ORDER_ID \
  --rpc-url $RPC_URL
```

---

### ✍️ Transaction Functions (Cost Gas)

#### Approve Tokens

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "approve(uint256)" AMOUNT \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY \
  --gas-price 10000000000 \
  --broadcast
```

#### Initiate Order

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "initiate(address,uint256,uint256,bytes32)" \
  REDEEMER TIMELOCK AMOUNT SECRET_HASH \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY \
  --gas-price 10000000000 \
  --broadcast
```

#### Redeem Order

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "redeem(bytes32,bytes32)" \
  ORDER_ID SECRET \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY \
  --gas-price 20000000000 \
  --broadcast
```

#### Refund Order (After Timelock)

```bash
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "refund(bytes32)" \
  ORDER_ID \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY \
  --gas-price 10000000000 \
  --broadcast
```

---

## 💡 Complete Example

### Scenario: Alice locks 5 USDC for Bob

```bash
# 1. Get addresses
ALICE=$(cast wallet address --private-key $ACCOUNT_1_PRIVATE_KEY)
BOB=$(cast wallet address --private-key $ACCOUNT_2_PRIVATE_KEY)

echo "Alice: $ALICE"
echo "Bob: $BOB"

# 2. Check Alice's USDC balance
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "checkBalance(address)" $ALICE \
  --rpc-url $RPC_URL

# 3. Alice initiates order (5 USDC = 5000000)
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "runInitiateOrder(address,uint256,uint256)" \
  $BOB 100 5000000 \
  --rpc-url $RPC_URL \
  --private-key $ACCOUNT_1_PRIVATE_KEY \
  --gas-price 10000000000 \
  --broadcast -vvv

# ⚠️ SAVE SECRET AND ORDER_ID FROM OUTPUT!

# 4. Bob redeems (replace with actual values)
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "runRedeemOrder(bytes32,bytes32)" \
  0xORDER_ID 0xSECRET \
  --rpc-url $RPC_URL \
  --private-key $ACCOUNT_2_PRIVATE_KEY \
  --gas-price 20000000000 \
  --broadcast -vvv

# 5. Verify Bob received USDC
forge script script/InteractHTLC.s.sol:InteractHTLC \
  --sig "checkBalance(address)" $BOB \
  --rpc-url $RPC_URL
```

---

## 🔧 Troubleshooting

### Transaction Pending Forever

**Cause:** Low gas price on Sepolia  
**Solution:** Increase gas price to 15-20 gwei

```bash
--gas-price 20000000000  # 20 gwei
```

### "Replacement Transaction Underpriced"

**Cause:** Previous transaction still pending  
**Solution:** Wait 5-10 minutes or use much higher gas (2x previous)

```bash
--gas-price 30000000000  # 30 gwei
```

### "Insufficient Funds for Gas"

**Cause:** No ETH in wallet  
**Solution:** Get Sepolia ETH from faucet

- https://sepoliafaucet.com/
- https://www.alchemy.com/faucets/ethereum-sepolia

### "Same Initiator and Redeemer"

**Cause:** Using same address for both  
**Solution:** Use different addresses for initiator and redeemer

### "Order Not Expired"

**Cause:** Trying to refund before timelock  
**Solution:** Wait for timelock to expire

```bash
# Check current block
cast block-number --rpc-url $RPC_URL

# Compare with: initiatedAt + timelock
```

---

## 📊 Amount Formatting

### USDC (6 decimals)

```
1 USDC = 1000000
5 USDC = 5000000
100 USDC = 100000000
```

### ERC20 (18 decimals)

```
1 token = 1000000000000000000
5 tokens = 5000000000000000000
100 tokens = 100000000000000000000
```

---

## ⚡ Gas Price Guide

### Sepolia Testnet

- **Slow:** 3-5 gwei (5-15 minutes)
- **Normal:** 10 gwei (1-3 minutes) ← Recommended
- **Fast:** 20 gwei (15-30 seconds)

### Conversion

```
1 gwei = 1000000000 wei
10 gwei = 10000000000 wei
20 gwei = 20000000000 wei
```

---

## 🔗 Useful Links

- **HTLC Contract:** [0x730Be401ef981D199a0560C87DfdDaFd3EC1C493](https://sepolia.etherscan.io/address/0x730Be401ef981D199a0560C87DfdDaFd3EC1C493)
- **Etherscan Sepolia:** https://sepolia.etherscan.io/
- **Sepolia Faucet:** https://sepoliafaucet.com/

---

## 📝 Notes

1. **Always save SECRET and ORDER_ID** when initiating orders
2. **Redeemer address must be different** from initiator address
3. **Timelock is in blocks**, not seconds (~12 seconds per block on Sepolia)
4. **Use higher gas prices** (15-20 gwei) to avoid stuck transactions
5. **Verify token decimals** before setting amounts (USDC = 6, most ERC20 = 18)
6. **Order is permanent** once created - can only be redeemed or refunded
7. **Secret reveals on-chain** when redeeming - anyone can see it after redemption

---

## 🎯 Quick Commands Reference

```bash
# Check balance
forge script script/InteractHTLC.s.sol:InteractHTLC --sig "checkBalance(address)" ADDRESS --rpc-url $RPC_URL

# Initiate order
forge script script/InteractHTLC.s.sol:InteractHTLC --sig "runInitiateOrder(address,uint256,uint256)" REDEEMER TIMELOCK AMOUNT --rpc-url $RPC_URL --private-key $PK --gas-price 10000000000 --broadcast -vvv

# Redeem order
forge script script/InteractHTLC.s.sol:InteractHTLC --sig "runRedeemOrder(bytes32,bytes32)" ORDER_ID SECRET --rpc-url $RPC_URL --private-key $PK --gas-price 20000000000 --broadcast -vvv

# Refund order
forge script script/InteractHTLC.s.sol:InteractHTLC --sig "runRefundOrder(bytes32)" ORDER_ID --rpc-url $RPC_URL --private-key $PK --gas-price 10000000000 --broadcast -vvv
```

---

**Happy atomic swapping! 🚀**
