output "role_arn" {
  value       = aws_iam_role.this.arn
  description = "ARN to set as the 'eks.amazonaws.com/role-arn' annotation on the Kubernetes service account."
}

output "role_name" {
  value       = aws_iam_role.this.name
  description = "IAM role name."
}
