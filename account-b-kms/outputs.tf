output "kms_key_arn" {
  description = "ARN of the KMS key to be used by OpenSearch Serverless in Account A"
  value       = aws_kms_key.opensearch_cross_account.arn
}

output "kms_key_id" {
  description = "ID of the KMS key"
  value       = aws_kms_key.opensearch_cross_account.key_id
}

output "kms_key_alias_arn" {
  description = "ARN of the KMS key alias"
  value       = aws_kms_alias.opensearch_cross_account.arn
}

output "kms_key_alias_name" {
  description = "Name of the KMS key alias"
  value       = aws_kms_alias.opensearch_cross_account.name
}

output "key_owner_account_id" {
  description = "AWS Account ID that owns this KMS key"
  value       = data.aws_caller_identity.current.account_id
}

output "consumer_account_id" {
  description = "AWS Account ID that is allowed to use this KMS key"
  value       = var.consumer_account_id
}

output "usage_instructions" {
  description = "Instructions for using this key in Account A"
  value       = <<-EOT
    
    ============================================================
    CROSS-ACCOUNT KMS KEY CREATED SUCCESSFULLY
    ============================================================
    
    To use this KMS key with OpenSearch Serverless in Account A:
    
    1. Switch to Account A credentials
    2. Navigate to: ../account-a-opensearch
    3. Run:
       terraform init
       terraform apply -var="kms_key_arn=${aws_kms_key.opensearch_cross_account.arn}"
    
    KMS Key ARN: ${aws_kms_key.opensearch_cross_account.arn}
    
    ============================================================
  EOT
}
