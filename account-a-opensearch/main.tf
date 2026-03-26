# -----------------------------------------------------------------------------
# OpenSearch Serverless Collection with Cross-Account KMS Encryption
# -----------------------------------------------------------------------------
# This configuration creates an OpenSearch Serverless collection in Account A
# that uses a KMS key from Account B for encryption at rest.
# -----------------------------------------------------------------------------

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# -----------------------------------------------------------------------------
# Local Variables
# -----------------------------------------------------------------------------

locals {
  # Extract KMS key account ID from ARN for documentation
  kms_key_account_id = regex("arn:aws:kms:[^:]+:([0-9]+):key/.*", var.kms_key_arn)[0]

  # Default principal for data access (current caller)
  default_principals = length(var.allowed_principal_arns) > 0 ? var.allowed_principal_arns : [
    data.aws_caller_identity.current.arn
  ]
}

# -----------------------------------------------------------------------------
# Encryption Security Policy
# -----------------------------------------------------------------------------
# This policy specifies that the collection should use the cross-account
# KMS key for encryption at rest. This is the KEY part of this PoC.
# -----------------------------------------------------------------------------

resource "aws_opensearchserverless_security_policy" "encryption" {
  name        = "${var.collection_name}-enc"
  type        = "encryption"
  description = "Encryption policy using cross-account KMS key from account ${local.kms_key_account_id}"

  policy = jsonencode({
    Rules = [
      {
        ResourceType = "collection"
        Resource = [
          "collection/${var.collection_name}"
        ]
      }
    ]
    # THIS IS THE CRITICAL PART: Using a KMS key from a different AWS account
    AWSOwnedKey = false
    KmsARN      = var.kms_key_arn
  })
}

# -----------------------------------------------------------------------------
# Network Security Policy
# -----------------------------------------------------------------------------
# Allows public access to the collection for demonstration purposes.
# In production, restrict this to specific VPCs or IP ranges.
# -----------------------------------------------------------------------------

resource "aws_opensearchserverless_security_policy" "network" {
  name        = "${var.collection_name}-network"
  type        = "network"
  description = "Network policy for cross-account KMS demo collection"

  policy = jsonencode([
    {
      Description = "Public access for demonstration"
      Rules = [
        {
          ResourceType = "collection"
          Resource = [
            "collection/${var.collection_name}"
          ]
        },
        {
          ResourceType = "dashboard"
          Resource = [
            "collection/${var.collection_name}"
          ]
        }
      ]
      AllowFromPublic = true
    }
  ])
}

# -----------------------------------------------------------------------------
# Data Access Policy
# -----------------------------------------------------------------------------
# Grants the specified principals access to the collection data.
# -----------------------------------------------------------------------------

resource "aws_opensearchserverless_access_policy" "data_access" {
  name        = "${var.collection_name}-access"
  type        = "data"
  description = "Data access policy for cross-account KMS demo collection"

  policy = jsonencode([
    {
      Description = "Access for authorized principals"
      Rules = [
        {
          ResourceType = "collection"
          Resource = [
            "collection/${var.collection_name}"
          ]
          Permission = [
            "aoss:CreateCollectionItems",
            "aoss:DeleteCollectionItems",
            "aoss:UpdateCollectionItems",
            "aoss:DescribeCollectionItems"
          ]
        },
        {
          ResourceType = "index"
          Resource = [
            "index/${var.collection_name}/*"
          ]
          Permission = [
            "aoss:CreateIndex",
            "aoss:DeleteIndex",
            "aoss:UpdateIndex",
            "aoss:DescribeIndex",
            "aoss:ReadDocument",
            "aoss:WriteDocument"
          ]
        }
      ]
      Principal = local.default_principals
    }
  ])
}

# -----------------------------------------------------------------------------
# OpenSearch Serverless Collection
# -----------------------------------------------------------------------------
# The collection that uses the cross-account KMS key for encryption.
# The encryption is configured through the encryption security policy.
# -----------------------------------------------------------------------------

resource "aws_opensearchserverless_collection" "main" {
  name        = var.collection_name
  type        = var.collection_type
  description = "OpenSearch Serverless collection with cross-account KMS encryption (Key from account ${local.kms_key_account_id})"

  # Ensure security policies are created before the collection
  depends_on = [
    aws_opensearchserverless_security_policy.encryption,
    aws_opensearchserverless_security_policy.network,
    aws_opensearchserverless_access_policy.data_access
  ]

  tags = {
    Name                   = var.collection_name
    CrossAccountKMS        = "true"
    KMSKeyOwnerAccount     = local.kms_key_account_id
    EncryptionType         = "CustomerManagedKey"
  }
}
