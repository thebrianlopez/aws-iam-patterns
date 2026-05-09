# aws-iam-patterns

Terraform modules for common AWS IAM architectural patterns. Each module is self-contained, parameterized, and ready to drop into an existing Terraform workspace.

## Modules

| Module | What it solves |
|--------|---------------|
| [cross-account-assume-role](./modules/cross-account-assume-role/) | ExternalId-gated `sts:AssumeRole` -- closes the confused-deputy vulnerability when a third party assumes roles in your account |
| [audit-log-pipeline](./modules/audit-log-pipeline/) | S3 + SQS + Lambda pipeline for shipping IAM and API audit events to a SIEM or log aggregator |
| [multi-account-saml-federation](./modules/multi-account-saml-federation/) | SAML provider + role topology for federating an IdP (Okta, OneLogin, Azure AD) into AWS with per-account role isolation |
| [irsa](./modules/irsa/) | IAM Roles for Service Accounts -- scopes AWS credentials to a specific Kubernetes service account, eliminates node-level IAM over-permission |

## Requirements

- Terraform >= 1.3
- AWS provider >= 5.0
- AWS credentials with IAM write access

## Usage

Each module has its own README with an example `module` block. See `examples/` for complete working configurations.

## License

MIT
