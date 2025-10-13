# 🏭 Smart Supply Chain Recall & Insurance

> Automated insurance claims for product recalls powered by blockchain oracles

## 📋 Overview

This smart contract system enables automatic insurance payouts when product recalls are triggered by trusted oracles. Manufacturers register product batches, consumers purchase insurance policies, and claims are processed automatically when recalls occur.

## ✨ Features

- 📦 **Product Batch Registration**: Manufacturers can register product batches with metadata
- 🛡️ **Insurance Policies**: Consumers can purchase insurance coverage for specific batches
- 🚨 **Oracle-Triggered Recalls**: Trusted oracles can trigger recalls for compromised batches
- 💰 **Automatic Claims Processing**: Instant payouts when valid claims are submitted
- 🔒 **Secure Fund Management**: Insurance pool managed by smart contract

## 🚀 Quick Start

### Prerequisites
- Clarinet installed
- Stacks wallet configured

### Deployment
```bash
clarinet deploy
```

## 🔧 Contract Functions

### 📝 Registration & Setup

#### `register-batch`
Register a new product batch
```clarity
(register-batch "Product Name" u1000)
```

#### `set-oracle`
Set the trusted oracle address (owner only)
```clarity
(set-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 💳 Insurance Operations

#### `purchase-insurance`
Buy insurance coverage for a product batch
```clarity
(purchase-insurance u1 u50 u1000 u52560)  ;; batch-id, premium, coverage, duration
```

#### `add-funds-to-pool`
Add funds to the insurance pool
```clarity
(add-funds-to-pool u10000)
```

### 🚨 Recall & Claims

#### `trigger-recall`
Trigger a recall for a batch (oracle only)
```clarity
(trigger-recall u1)
```

#### `process-claim`
Process an insurance claim for a recalled batch
```clarity
(process-claim u1)
```

## 📊 Read Functions

- `get-batch-info`: Get batch details
- `get-policy-info`: Get insurance policy details
- `get-claim-status`: Check claim status
- `get-pool-balance`: View insurance pool balance
- `get-oracle-address`: Get current oracle address

## 🔒 Access Control

- **Contract Owner**: Can set oracle address
- **Oracle**: Can trigger recalls
- **Anyone**: Can register batches, purchase insurance, and process claims

## 📝 Error Codes

| Code | Description |
|------|-------------|
| 100  | Owner only operation |
| 101  | Resource not found |
| 102  | Resource already exists |
| 103  | Insufficient funds |
| 104  | Invalid batch |
| 105  | Claim already processed |
| 106  | No valid insurance policy |

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 🏗️ Architecture

The contract manages three main data structures:
- **Product Batches**: Track manufactured products and recall status
- **Insurance Policies**: Store coverage details and validity periods
- **Processed Claims**: Prevent double-spending of claims

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Submit a pull request

## 📄 License

MIT License

---

*Built with ❤️ on Stacks blockchain*

