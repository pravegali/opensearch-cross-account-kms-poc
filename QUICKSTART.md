# Quick Start Guide

## Prerequisites Checklist

- [ ] AWS CLI installed and configured
- [ ] Terraform >= 1.5.0 installed
- [ ] Access to two AWS accounts (Account A and Account B)
- [ ] IAM permissions to create KMS keys (Account B)
- [ ] IAM permissions to create OpenSearch Serverless resources (Account A)

## Step-by-Step Deployment

### 1. Set Up AWS Credentials

You'll need to switch between two AWS accounts. Use AWS CLI profiles:

```bash
# Configure Account B (KMS Key Owner)
aws configure --profile account-b

# Configure Account A (OpenSearch Consumer)  
aws configure --profile account-a
```

### 2. Get Account IDs

```bash
# Get Account A ID
aws sts get-caller-identity --profile account-a --query Account --output text

# Get Account B ID
aws sts get-caller-identity --profile account-b --query Account --output text
```

### 3. Deploy KMS Key in Account B

```powershell
cd account-b-kms

# Copy example variables
Copy-Item terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars - set consumer_account_id to Account A's ID
notepad terraform.tfvars

# Deploy
$env:AWS_PROFILE = "account-b"
terraform init
terraform plan
terraform apply
```

**Save the KMS key ARN from the output!**

### 4. Deploy OpenSearch Serverless in Account A

```powershell
cd ..\account-a-opensearch

# Copy example variables
Copy-Item terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars - set kms_key_arn from Step 3
notepad terraform.tfvars

# Deploy
$env:AWS_PROFILE = "account-a"
terraform init
terraform plan
terraform apply
```

### 5. Verify Cross-Account Encryption

```powershell
# Run verification script
$env:AWS_PROFILE = "account-a"
..\scripts\Verify-Encryption.ps1
```

## Expected Output

After successful deployment, you should see:
- Collection status: `ACTIVE`
- Cross-account verification: `VERIFIED`
- Encryption using KMS key from a different account

## Troubleshooting

### Error: "Access Denied" when creating collection

**Cause**: KMS key policy doesn't allow cross-account access.

**Solution**: Verify the KMS key policy includes:
- Consumer account root principal
- OpenSearch Serverless service principal (`aoss.amazonaws.com`)

### Error: "Invalid KMS ARN"

**Cause**: The KMS ARN format is incorrect or the key doesn't exist.

**Solution**: 
- Verify the KMS key exists in Account B
- Check the ARN format: `arn:aws:kms:REGION:ACCOUNT_ID:key/KEY_ID`

### Collection stuck in "CREATING" status

**Cause**: KMS key permissions not properly configured.

**Solution**: 
- Check KMS key policy allows `CreateGrant` for the consumer account
- Verify the OpenSearch service principal has required permissions

## Cleanup

```powershell
# Destroy in reverse order
cd account-a-opensearch
$env:AWS_PROFILE = "account-a"
terraform destroy

cd ..\account-b-kms
$env:AWS_PROFILE = "account-b"
terraform destroy
```

## Cost Considerations

| Resource | Account | Estimated Cost |
|----------|---------|----------------|
| KMS Key | Account B | ~$1/month + usage |
| OpenSearch Serverless | Account A | Varies by usage (OCU billing) |

**Note**: OpenSearch Serverless has a minimum of 2 OCUs per collection, which can incur significant costs. Delete resources after testing.
