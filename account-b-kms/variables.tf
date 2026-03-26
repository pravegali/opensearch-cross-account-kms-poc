variable "aws_region" {
  description = "AWS region for the KMS key"
  type        = string
  default     = "us-east-1"
}

variable "consumer_account_id" {
  description = "AWS Account ID that will consume this KMS key (Account A - OpenSearch account)"
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.consumer_account_id))
    error_message = "Consumer account ID must be a valid 12-digit AWS account ID."
  }
}

variable "key_alias" {
  description = "Alias for the KMS key"
  type        = string
  default     = "opensearch-serverless-cross-account"
}

variable "key_deletion_window" {
  description = "Duration in days after which the key is deleted after destruction"
  type        = number
  default     = 7
}
