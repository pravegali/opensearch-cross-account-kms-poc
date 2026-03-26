variable "aws_region" {
  description = "AWS region for OpenSearch Serverless (must match KMS key region)"
  type        = string
  default     = "us-east-1"
}

variable "kms_key_arn" {
  description = "ARN of the cross-account KMS key from Account B"
  type        = string

  validation {
    condition     = can(regex("^arn:aws:kms:[a-z0-9-]+:[0-9]{12}:key/[a-f0-9-]+$", var.kms_key_arn))
    error_message = "KMS key ARN must be a valid AWS KMS key ARN format."
  }
}

variable "collection_name" {
  description = "Name for the OpenSearch Serverless collection"
  type        = string
  default     = "cross-account-kms-demo"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,31}$", var.collection_name))
    error_message = "Collection name must be 3-32 characters, start with a letter, and contain only lowercase letters, numbers, and hyphens."
  }
}

variable "collection_type" {
  description = "Type of OpenSearch Serverless collection (SEARCH, TIMESERIES, or VECTORSEARCH)"
  type        = string
  default     = "SEARCH"

  validation {
    condition     = contains(["SEARCH", "TIMESERIES", "VECTORSEARCH"], var.collection_type)
    error_message = "Collection type must be one of: SEARCH, TIMESERIES, VECTORSEARCH."
  }
}

variable "allowed_principal_arns" {
  description = "List of IAM principal ARNs allowed to access the collection"
  type        = list(string)
  default     = []
}
