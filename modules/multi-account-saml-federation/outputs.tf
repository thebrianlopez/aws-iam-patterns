output "saml_provider_arn" {
  description = "ARN of the SAML identity provider"
  value       = aws_iam_saml_provider.this.arn
}

output "role_arns" {
  description = "Map of role name to ARN"
  value       = { for name, role in aws_iam_role.saml_roles : name => role.arn }
}
