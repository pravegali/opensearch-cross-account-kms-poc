# OpenSearch Serverless Cross-Account KMS Encryption PoC

## Overview

This proof of concept demonstrates that an **Amazon OpenSearch Serverless collection** created in one AWS account can use a **KMS key from a different AWS account** for data encryption at rest.

## Architecture

```
┌─────────────────────────────────────┐     ┌─────────────────────────────────────┐
│         AWS Account A               │     │         AWS Account B               │
│    (OpenSearch Consumer)            │     │       (KMS Key Owner)               │
│                                     │     │                                     │
│  ┌─────────────────────────────┐    │     │  ┌─────────────────────────────┐    │
│  │  OpenSearch Serverless      │    │     │  │      KMS Key                │    │
│  │  Collection                 │◄───┼─────┼──│  (Customer Managed)         │    │
│  │  - Encrypted at rest        │    │     │  │                             │    │
│  │  - Uses cross-account key   │    │     │  │  Key Policy allows:         │    │
│  └─────────────────────────────┘    │     │  │  - Account A access         │    │
│                                     │     │  │  - OpenSearch service       │    │
│  ┌─────────────────────────────┐    │     │  └─────────────────────────────┘    │
│  │  Encryption Policy          │    │     │                                     │
│  │  - References cross-account │    │     │                                     │
│  │    KMS key ARN              │    │     │                                     │
│  └─────────────────────────────┘    │     │                                     │
│                                     │     │                                     │
│  ┌─────────────────────────────┐    │     │                                     │
│  │  Network/Data Access        │    │     │                                     │
│  │  Policies                   │    │     │                                     │
│  └─────────────────────────────┘    │     │                                     │
└─────────────────────────────────────┘     └─────────────────────────────────────┘
```

## Key Concepts

### Cross-Account KMS Key Sharing

For OpenSearch Serverless to use a KMS key from another account, the key policy must:

1. **Allow the consuming account's root** to use the key
2. **Grant the OpenSearch service principal** (`aoss.amazonaws.com`) permission to use the key
3. **Allow necessary cryptographic operations**: `Encrypt`, `Decrypt`, `GenerateDataKey*`, `DescribeKey`, `CreateGrant`

### OpenSearch Serverless Encryption Policy

The encryption policy in Account A references the full ARN of the KMS key in Account B:
```json
{
  "Rules": [
    {
      "ResourceType": "collection",
      "Resource": ["collection/my-collection"]
    }
  ],
  "KmsARN": "arn:aws:kms:us-east-1:ACCOUNT_B_ID:key/key-id"
}
```

## Prerequisites

- AWS CLI configured with credentials for both accounts
- Terraform >= 1.5.0
- Two AWS accounts (Account A and Account B)

## Deployment Steps

### Step 1: Deploy KMS Key in Account B

```bash
cd account-b-kms
terraform init
terraform plan -var="consumer_account_id=YOUR_ACCOUNT_A_ID"
terraform apply -var="consumer_account_id=YOUR_ACCOUNT_A_ID"
```

Note the KMS key ARN from the output.

### Step 2: Deploy OpenSearch Serverless in Account A

```bash
cd account-a-opensearch
terraform init
terraform plan -var="kms_key_arn=arn:aws:kms:us-east-1:ACCOUNT_B:key/KEY_ID"
terraform apply -var="kms_key_arn=arn:aws:kms:us-east-1:ACCOUNT_B:key/KEY_ID"
```

## Verification

After deployment, verify the encryption configuration:

```bash
# In Account A, describe the collection
aws opensearchserverless get-security-policy \
    --name cross-account-encryption-policy \
    --type encryption

# Verify the collection is using the cross-account key
aws opensearchserverless batch-get-collection \
    --names cross-account-kms-demo
```

## Files Structure

```
.
├── README.md
├── account-a-opensearch/        # OpenSearch Serverless (Consumer Account)
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── providers.tf
├── account-b-kms/               # KMS Key (Owner Account)
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── providers.tf
└── scripts/
    └── verify-encryption.sh
```

## Important Notes

1. **Region Consistency**: The KMS key and OpenSearch Serverless collection must be in the same AWS region.

2. **Key Policy is Critical**: The KMS key policy must explicitly grant access to:
   - The consuming account (Account A)
   - The OpenSearch Serverless service principal (`aoss.amazonaws.com`)

3. **Encryption Policy Immutability**: Once an OpenSearch Serverless collection is created with an encryption policy, the KMS key cannot be changed.

4. **Billing**: KMS key usage charges apply in Account B (key owner), while OpenSearch Serverless charges apply in Account A.

## Cleanup

```bash
# Destroy in reverse order
cd account-a-opensearch && terraform destroy
cd account-b-kms && terraform destroy
```

## References

- [OpenSearch Serverless Encryption](https://docs.aws.amazon.com/opensearch-service/latest/developerguide/serverless-encryption.html)
- [KMS Cross-Account Key Access](https://docs.aws.amazon.com/kms/latest/developerguide/key-policy-modifying-external-accounts.html)
- [OpenSearch Serverless Security Policies](https://docs.aws.amazon.com/opensearch-service/latest/developerguide/serverless-security.html)
