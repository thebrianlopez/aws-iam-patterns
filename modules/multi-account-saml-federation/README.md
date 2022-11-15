# multi-account-saml-federation

Provisions an IAM SAML identity provider and a set of federated roles in a single AWS account. Intended to be called once per account in a multi-account setup, with each account getting its own SAML provider and a role topology scoped to that account's responsibilities.

## Why per-account SAML providers

A single SAML provider at the management account level sounds simpler, but it creates a blast-radius problem: a misconfigured trust policy in one account can grant cross-account access. Per-account providers enforce account isolation at the IdP trust boundary, not just at the IAM policy level.

## Usage

```hcl
module "saml_federation" {
  source = "github.com/thebrianlopez/aws-iam-patterns//modules/multi-account-saml-federation"

  saml_provider_name     = "okta"
  saml_metadata_document = file("${path.module}/okta-metadata.xml")
  account_id             = data.aws_caller_identity.current.account_id

  roles = {
    "engineering-readonly" = {
      description  = "Read-only access for engineering staff via IdP"
      policy_arns  = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    }
    "engineering-admin" = {
      description  = "Admin access for senior engineering staff via IdP"
      policy_arns  = ["arn:aws:iam::aws:policy/AdministratorAccess"]
      max_session_seconds = 7200
    }
  }

  tags = {
    ManagedBy = "terraform"
    Module    = "multi-account-saml-federation"
  }
}
```

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `saml_provider_name` | string | required | Name for the IAM SAML provider |
| `saml_metadata_document` | string | required | XML metadata from your IdP |
| `account_id` | string | required | Target AWS account ID |
| `roles` | map(object) | `{}` | Roles to create, keyed by role name |
| `iam_path` | string | `"/"` | IAM path prefix |
| `tags` | map(string) | `{}` | Tags applied to all resources |

## Outputs

| Name | Description |
|------|-------------|
| `saml_provider_arn` | ARN of the created SAML provider |
| `role_arns` | Map of role name to ARN |

## Multi-account pattern

Call this module once per account using a `for_each` over your account map, or call it in separate Terraform workspaces per account (preferred for blast-radius isolation):

```hcl
# In workspaces/production/main.tf
module "saml" {
  source                 = "../../modules/multi-account-saml-federation"
  saml_provider_name     = "okta"
  saml_metadata_document = file("${path.module}/okta-metadata.xml")
  account_id             = "123456789012"
  roles = {
    "prod-readonly" = {
      description = "Production read-only access"
      policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    }
  }
}
```

## Getting the metadata XML

- **Okta:** Admin > Applications > your AWS app > Sign On > SAML Signing Certificates > Download metadata
- **OneLogin:** Administration > Apps > your AWS app > SSO > Issuer URL (download XML)
- **Azure AD:** Enterprise Applications > your app > Single sign-on > Federation Metadata XML

The metadata document must be kept up to date when IdP certificates rotate. Automate this by fetching the metadata URL in CI and updating the Terraform variable.
