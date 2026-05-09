variable "role_name" {
  type        = string
  description = "Name of the IAM role. Convention: use the service name (e.g. 'external-dns', 'aws-load-balancer-controller')."
}

variable "oidc_provider_arn" {
  type        = string
  description = "ARN of the EKS cluster's OIDC provider. Found in the EKS console under 'Configuration > Authentication', or via: aws eks describe-cluster --name <cluster> --query 'cluster.identity.oidc.issuer'."
}

variable "oidc_provider_url" {
  type        = string
  description = "URL of the OIDC provider without the https:// prefix (e.g. 'oidc.eks.us-east-1.amazonaws.com/id/EXAMPLED539D4633E53DE1B71EXAMPLE'). Used as the condition variable key prefix."
}

variable "namespace" {
  type        = string
  description = "Kubernetes namespace the service account lives in."
}

variable "service_account_name" {
  type        = string
  description = "Kubernetes service account name that will annotate with this role ARN. Must match exactly -- IRSA enforces this at the trust policy level."
}

variable "managed_policy_arns" {
  type        = list(string)
  default     = []
  description = "AWS managed or customer-managed policy ARNs to attach."
}

variable "inline_policy_json" {
  type        = string
  default     = null
  description = "Optional inline policy JSON. Use when the permission set is specific to this workload and not reusable across roles."
}

variable "tags" {
  type    = map(string)
  default = {}
}
