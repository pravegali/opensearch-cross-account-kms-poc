# -----------------------------------------------------------------------------
# KMS Key for Cross-Account OpenSearch Serverless Encryption
# -----------------------------------------------------------------------------
# This KMS key is created in Account B and shared with Account A for use
# with OpenSearch Serverless encryption at rest.
# -----------------------------------------------------------------------------

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# -----------------------------------------------------------------------------
# KMS Key Policy Document
# -----------------------------------------------------------------------------
# This policy grants:
# 1. Full access to the key owner account (Account B)
# 2. Usage permissions to the consumer account (Account A)
# 3. Required permissions for OpenSearch Serverless service principal
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "kms_key_policy" {
  # Statement 1: Allow key owner account full access
  statement {
    sid    = "AllowKeyOwnerAccountFullAccess"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }

  # Statement 2: Allow consumer account to use the key
  statement {
    sid    = "AllowConsumerAccountUsage"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${var.consumer_account_id}:root"]
    }

    actions = [
      "kms:Encrypt",
      "kms:Decrypt",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:DescribeKey",
    ]

    resources = ["*"]
  }

  # Statement 3: Allow consumer account to create/manage grants
  # This is required for OpenSearch Serverless to create grants on the key
  statement {
    sid    = "AllowConsumerAccountGrantOperations"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${var.consumer_account_id}:root"]
    }

    actions = [
      "kms:CreateGrant",
      "kms:ListGrants",
      "kms:RevokeGrant",
    ]

    resources = ["*"]

    condition {
      test     = "Bool"
      variable = "kms:GrantIsForAWSResource"
      values   = ["true"]
    }
  }

  # Statement 4: Allow OpenSearch Serverless service principal
  # This is CRITICAL for cross-account OpenSearch Serverless encryption
  statement {
    sid    = "AllowOpenSearchServerlessService"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["aoss.amazonaws.com"]
    }

    actions = [
      "kms:Encrypt",
      "kms:Decrypt",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:DescribeKey",
      "kms:CreateGrant",
    ]

    resources = ["*"]

    # Condition to ensure the request comes from the consumer account's OpenSearch
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.consumer_account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:aws:aoss:${data.aws_region.current.name}:${var.consumer_account_id}:collection/*"]
    }
  }
}

# -----------------------------------------------------------------------------
# KMS Key
# -----------------------------------------------------------------------------

resource "aws_kms_key" "opensearch_cross_account" {
  description              = "KMS key for cross-account OpenSearch Serverless encryption (shared with account ${var.consumer_account_id})"
  deletion_window_in_days  = var.key_deletion_window
  enable_key_rotation      = true
  is_enabled               = true
  multi_region             = false
  customer_master_key_spec = "SYMMETRIC_DEFAULT"
  key_usage                = "ENCRYPT_DECRYPT"

  policy = data.aws_iam_policy_document.kms_key_policy.json

  tags = {
    Name                = "opensearch-serverless-cross-account-key"
    Purpose             = "Cross-account encryption for OpenSearch Serverless"
    ConsumerAccountId   = var.consumer_account_id
    SharedWithOpenSearch = "true"
  }
}

# -----------------------------------------------------------------------------
# KMS Key Alias
# -----------------------------------------------------------------------------

resource "aws_kms_alias" "opensearch_cross_account" {
  name          = "alias/${var.key_alias}"
  target_key_id = aws_kms_key.opensearch_cross_account.key_id
}
