# -----------------------------------------------------------------------------
# Verification Script for Cross-Account KMS OpenSearch Serverless Encryption
# -----------------------------------------------------------------------------
# PowerShell version - Basic
# -----------------------------------------------------------------------------

param(
    [string]$CollectionName = "cross-account-kms-demo",
    [string]$AwsProfile = "account-a",
    [string]$AwsRegion = "us-east-1"
)

$EncryptionPolicyName = "$CollectionName-enc"

Write-Host "============================================================"
Write-Host "Cross-Account KMS Encryption Verification"
Write-Host "============================================================"
Write-Host ""
Write-Host "Using AWS Profile: $AwsProfile"
Write-Host "Using AWS Region : $AwsRegion"
Write-Host "Collection Name  : $CollectionName"
Write-Host ""

# Get current account ID
$CurrentAccount = aws sts get-caller-identity --profile $AwsProfile --region $AwsRegion --query "Account" --output text
Write-Host "Current AWS Account: $CurrentAccount"
Write-Host ""

# Step 1: Get the encryption policy
Write-Host "Step 1: Retrieving encryption policy..."
Write-Host "----------------------------------------"

$policy = aws opensearchserverless get-security-policy `
    --name $EncryptionPolicyName `
    --type encryption `
    --profile $AwsProfile `
    --region $AwsRegion `
    --output json | ConvertFrom-Json

if (-not $policy) {
    Write-Host "ERROR: Could not retrieve encryption policy" -ForegroundColor Red
    exit 1
}

$encPolicy = $policy.securityPolicyDetail.policy

Write-Host "Encryption Policy:"
$encPolicy | ConvertTo-Json -Depth 10
Write-Host ""

# Step 2: Extract KMS ARN from policy
Write-Host "Step 2: Verifying KMS key configuration..."
Write-Host "-------------------------------------------"

$KmsArn = $encPolicy.KmsARN
$AwsOwned = $encPolicy.AWSOwnedKey

if (-not $KmsArn -or $AwsOwned -eq $true) {
    Write-Host "WARNING: Collection is using AWS-owned key, not customer-managed key" -ForegroundColor Yellow
    exit 1
}

Write-Host "KMS Key ARN: $KmsArn"
Write-Host ""

# Step 3: Extract account ID from KMS ARN
if ($KmsArn -match "arn:aws:kms:[^:]+:(\d+):key/") {
    $KmsAccount = $Matches[1]
}
else {
    Write-Host "ERROR: Could not parse account ID from KMS ARN: $KmsArn" -ForegroundColor Red
    exit 1
}

Write-Host "KMS Key Owner Account: $KmsAccount"
Write-Host "Collection Owner Account: $CurrentAccount"
Write-Host ""

# Step 4: Verify cross-account
Write-Host "Step 3: Cross-account verification..."
Write-Host "--------------------------------------"

if ($KmsAccount -ne $CurrentAccount) {
    Write-Host "VERIFIED: Cross-account KMS encryption is configured" -ForegroundColor Green
    Write-Host ""
    Write-Host "The OpenSearch Serverless collection in account $CurrentAccount"
    Write-Host "is using a KMS key from account $KmsAccount for encryption at rest."
}
else {
    Write-Host "WARNING: Same account - KMS key and collection are in the same account" -ForegroundColor Yellow
    Write-Host "This is a valid configuration but not cross-account."
}

Write-Host ""

# Step 5: Get collection details
Write-Host "Step 4: Collection status..."
Write-Host "----------------------------"

$CollectionDetails = aws opensearchserverless batch-get-collection `
    --names $CollectionName `
    --profile $AwsProfile `
    --region $AwsRegion `
    --query "collectionDetails[0]" `
    --output json | ConvertFrom-Json

if ($CollectionDetails) {
    Write-Host "Collection Details:"
    Write-Host "  Name  : $($CollectionDetails.name)"
    Write-Host "  Status: $($CollectionDetails.status)"
    Write-Host "  ARN   : $($CollectionDetails.arn)"
    Write-Host "  Type  : $($CollectionDetails.type)"
    Write-Host ""

    if ($CollectionDetails.status -eq "ACTIVE") {
        Write-Host "Collection is ACTIVE" -ForegroundColor Green
    }
    else {
        Write-Host "Collection status: $($CollectionDetails.status)" -ForegroundColor Yellow
    }
}
else {
    Write-Host "ERROR: Collection '$CollectionName' not found" -ForegroundColor Red
}

Write-Host ""
Write-Host "============================================================"
Write-Host "Verification Complete"
Write-Host "============================================================"
