variable "role_name" {
  description = "Name of the IAM role to create in the target account"
  type        = string
}

variable "trusted_account_id" {
  description = "AWS account ID that is allowed to assume this role"
  type        = string
}

variable "trusted_principal_arn" {
  description = "ARN of the IAM principal (role or user) in the trusted account allowed to assume this role. Narrows access below the account level."
  type        = string
}

variable "external_id" {
  description = "ExternalId value the caller must present. Must be a shared secret agreed out-of-band with the caller. Required — this module does not support creating roles without ExternalId."
  type        = string
  sensitive   = true
}

variable "policy_arns" {
  description = "List of IAM policy ARNs to attach to the role"
  type        = list(string)
  default     = []
}

variable "inline_policies" {
  description = "Map of policy name to JSON policy document to attach inline"
  type        = map(string)
  default     = {}
}

variable "max_session_seconds" {
  description = "Maximum session duration in seconds (900-43200)"
  type        = number
  default     = 3600

  validation {
    condition     = var.max_session_seconds >= 900 && var.max_session_seconds <= 43200
    error_message = "max_session_seconds must be between 900 and 43200."
  }
}

variable "description" {
  description = "Human-readable description of the role's purpose"
  type        = string
  default     = ""
}

variable "iam_path" {
  description = "IAM path prefix"
  type        = string
  default     = "/"
}

variable "tags" {
  description = "Tags to apply to the role"
  type        = map(string)
  default     = {}
}
