variable "saml_provider_name" {
  description = "Name for the IAM SAML identity provider (e.g. 'okta', 'onelogin')"
  type        = string
}

variable "saml_metadata_document" {
  description = "XML metadata document from your IdP. Obtain from your IdP's SAML setup page."
  type        = string
}

variable "account_id" {
  description = "AWS account ID where the SAML provider and roles will be created"
  type        = string
}

variable "roles" {
  description = "Map of role name to role configuration"
  type = map(object({
    description     = string
    policy_arns     = list(string)
    max_session_seconds = optional(number, 3600)
  }))
  default = {}
}

variable "iam_path" {
  description = "IAM path prefix for all resources created by this module"
  type        = string
  default     = "/"
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
