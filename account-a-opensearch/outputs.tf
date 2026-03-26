output "collection_arn" {
  description = "ARN of the OpenSearch Serverless collection"
  value       = aws_opensearchserverless_collection.main.arn
}

output "collection_id" {
  description = "ID of the OpenSearch Serverless collection"
  value       = aws_opensearchserverless_collection.main.id
}

output "collection_endpoint" {
  description = "Endpoint URL for the OpenSearch Serverless collection"
  value       = aws_opensearchserverless_collection.main.collection_endpoint
}

output "dashboard_endpoint" {
  description = "Dashboard endpoint URL for the OpenSearch Serverless collection"
  value       = aws_opensearchserverless_collection.main.dashboard_endpoint
}

output "collection_name" {
  description = "Name of the OpenSearch Serverless collection"
  value       = aws_opensearchserverless_collection.main.name
}

output "encryption_policy_name" {
  description = "Name of the encryption security policy"
  value       = aws_opensearchserverless_security_policy.encryption.name
}

output "kms_key_arn_used" {
  description = "ARN of the cross-account KMS key used for encryption"
  value       = var.kms_key_arn
}

output "kms_key_owner_account" {
  description = "AWS Account ID that owns the KMS key"
  value       = local.kms_key_account_id
}

output "collection_owner_account" {
  description = "AWS Account ID that owns the OpenSearch collection"
  value       = data.aws_caller_identity.current.account_id
}

output "cross_account_verification" {
  description = "Verification that cross-account KMS encryption is configured"
  value       = <<-EOT
    
    ============================================================
    CROSS-ACCOUNT KMS ENCRYPTION VERIFICATION
    ============================================================
    
    Collection Owner Account:  ${data.aws_caller_identity.current.account_id}
    KMS Key Owner Account:     ${local.kms_key_account_id}
    
    Cross-Account Setup:       ${data.aws_caller_identity.current.account_id != local.kms_key_account_id ? "✓ VERIFIED" : "✗ SAME ACCOUNT"}
    
    Collection Name:           ${var.collection_name}
    Collection Endpoint:       ${aws_opensearchserverless_collection.main.collection_endpoint}
    
    KMS Key ARN:               ${var.kms_key_arn}
    
    To verify encryption via AWS CLI:
    
    aws opensearchserverless get-security-policy \
        --name ${aws_opensearchserverless_security_policy.encryption.name} \
        --type encryption \
        --query 'securityPolicyDetail.policy' \
        --output text | jq .
    
    ============================================================
  EOT
}
