variable "name_prefix" {
  description = "Prefix for all resource names (e.g. 'prod-audit', 'staging-audit')"
  type        = string
}

variable "log_retention_days" {
  description = "Number of days to retain raw audit logs in S3 before transitioning to Glacier"
  type        = number
  default     = 90
}

variable "glacier_transition_days" {
  description = "Days after ingestion before objects transition to Glacier (must be > log_retention_days)"
  type        = number
  default     = 365
}

variable "siem_destination_arn" {
  description = "ARN of the downstream destination (Kinesis Firehose, SQS queue, or Lambda) to forward processed events. Leave empty to disable forwarding and only archive to S3."
  type        = string
  default     = ""
}

variable "lambda_runtime" {
  description = "Lambda runtime for the processor function"
  type        = string
  default     = "python3.12"
}

variable "lambda_memory_mb" {
  description = "Lambda memory allocation in MB"
  type        = number
  default     = 256
}

variable "lambda_timeout_seconds" {
  description = "Lambda timeout in seconds"
  type        = number
  default     = 60
}

variable "enable_versioning" {
  description = "Enable S3 bucket versioning on the audit log bucket"
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "ARN of a KMS key for S3 server-side encryption. If empty, uses AES256."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
