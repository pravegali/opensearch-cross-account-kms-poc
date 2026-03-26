#!/bin/bash
# -----------------------------------------------------------------------------
# Verification Script for Cross-Account KMS OpenSearch Serverless Encryption
# -----------------------------------------------------------------------------
# This script verifies that the OpenSearch Serverless collection is properly
# configured to use a cross-account KMS key for encryption at rest.
# -----------------------------------------------------------------------------

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
COLLECTION_NAME="${1:-cross-account-kms-demo}"
ENCRYPTION_POLICY_NAME="${COLLECTION_NAME}-encryption"

echo "============================================================"
echo "Cross-Account KMS Encryption Verification"
echo "============================================================"
echo ""

# Get current account ID
CURRENT_ACCOUNT=$(aws sts get-caller-identity --query 'Account' --output text)
echo "Current AWS Account: ${CURRENT_ACCOUNT}"
echo ""

# Step 1: Get the encryption policy
echo "Step 1: Retrieving encryption policy..."
echo "----------------------------------------"

ENCRYPTION_POLICY=$(aws opensearchserverless get-security-policy \
    --name "${ENCRYPTION_POLICY_NAME}" \
    --type encryption \
    --query 'securityPolicyDetail.policy' \
    --output text 2>/dev/null || echo "NOT_FOUND")

if [ "$ENCRYPTION_POLICY" == "NOT_FOUND" ]; then
    echo -e "${RED}✗ Encryption policy '${ENCRYPTION_POLICY_NAME}' not found${NC}"
    exit 1
fi

echo "Encryption Policy:"
echo "${ENCRYPTION_POLICY}" | jq .
echo ""

# Step 2: Extract KMS ARN from policy
echo "Step 2: Verifying KMS key configuration..."
echo "-------------------------------------------"

KMS_ARN=$(echo "${ENCRYPTION_POLICY}" | jq -r '.KmsARN // "NOT_SET"')
AWS_OWNED=$(echo "${ENCRYPTION_POLICY}" | jq -r '.AWSOwnedKey // "true"')

if [ "$KMS_ARN" == "NOT_SET" ] || [ "$AWS_OWNED" == "true" ]; then
    echo -e "${YELLOW}⚠ Collection is using AWS-owned key, not customer-managed key${NC}"
    exit 1
fi

echo "KMS Key ARN: ${KMS_ARN}"
echo ""

# Step 3: Extract account ID from KMS ARN
KMS_ACCOUNT=$(echo "${KMS_ARN}" | sed -n 's/.*:kms:[^:]*:\([0-9]*\):key.*/\1/p')
echo "KMS Key Owner Account: ${KMS_ACCOUNT}"
echo "Collection Owner Account: ${CURRENT_ACCOUNT}"
echo ""

# Step 4: Verify cross-account
echo "Step 3: Cross-account verification..."
echo "--------------------------------------"

if [ "$KMS_ACCOUNT" != "$CURRENT_ACCOUNT" ]; then
    echo -e "${GREEN}✓ VERIFIED: Cross-account KMS encryption is configured${NC}"
    echo ""
    echo "The OpenSearch Serverless collection in account ${CURRENT_ACCOUNT}"
    echo "is using a KMS key from account ${KMS_ACCOUNT} for encryption at rest."
else
    echo -e "${YELLOW}⚠ Same account: KMS key and collection are in the same account${NC}"
    echo "This is a valid configuration but not cross-account."
fi

echo ""

# Step 5: Get collection details
echo "Step 4: Collection status..."
echo "----------------------------"

COLLECTION_STATUS=$(aws opensearchserverless batch-get-collection \
    --names "${COLLECTION_NAME}" \
    --query 'collectionDetails[0]' \
    --output json 2>/dev/null || echo "NOT_FOUND")

if [ "$COLLECTION_STATUS" == "NOT_FOUND" ]; then
    echo -e "${RED}✗ Collection '${COLLECTION_NAME}' not found${NC}"
else
    echo "Collection Details:"
    echo "${COLLECTION_STATUS}" | jq '{name: .name, status: .status, arn: .arn, type: .type}'
    
    STATUS=$(echo "${COLLECTION_STATUS}" | jq -r '.status')
    if [ "$STATUS" == "ACTIVE" ]; then
        echo -e "${GREEN}✓ Collection is ACTIVE${NC}"
    else
        echo -e "${YELLOW}⚠ Collection status: ${STATUS}${NC}"
    fi
fi

echo ""
echo "============================================================"
echo "Verification Complete"
echo "============================================================"
