# cross-account-assume-role

Creates an IAM role in the current account that a specified principal in another account can assume, protected by an `ExternalId` condition.

## The confused-deputy problem

Without `ExternalId`, any service that can call `sts:AssumeRole` can potentially be tricked into assuming your role. Here is the attack:

1. You create a role that trusts Account B (a vendor's account).
2. A malicious customer of that vendor tricks the vendor's service into making API calls on the vendor's behalf.
3. The vendor's service calls `sts:AssumeRole` for your role using the vendor's own identity — which you trusted.
4. The attacker now has the vendor's service operating in your account without your knowledge.

`ExternalId` closes this by requiring the caller to present a shared secret you agreed on out-of-band. The attacker cannot forge your `ExternalId` because they do not know it. The vendor's service is only allowed to assume your role when it presents the correct value.

AWS documentation: [How to Use an External ID When Granting Access to Your AWS Resources to a Third Party](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_create_for-user_externalid.html)

## Usage

```hcl
module "vendor_access" {
  source = "github.com/thebrianlopez/aws-iam-patterns//modules/cross-account-assume-role"

  role_name             = "vendor-integration-role"
  trusted_account_id    = "123456789012"          # vendor's AWS account ID
  trusted_principal_arn = "arn:aws:iam::123456789012:role/vendor-service-role"
  external_id           = var.vendor_external_id  # from secrets manager, never hardcoded

  description = "Allows vendor service to read S3 objects for data ingestion"

  inline_policies = {
    "vendor-s3-read" = jsonencode({
      Version = "2012-10-17"
      Statement = [{
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:ListBucket"]
        Resource = [
          "arn:aws:s3:::my-data-bucket",
          "arn:aws:s3:::my-data-bucket/*"
        ]
      }]
    })
  }

  tags = {
    ManagedBy = "terraform"
    Vendor    = "example-vendor"
  }
}
```

## ExternalId generation and storage

Generate a random value and store it in Secrets Manager:

```hcl
resource "random_uuid" "external_id" {}

resource "aws_secretsmanager_secret" "vendor_external_id" {
  name = "vendor/example-vendor/external-id"
}

resource "aws_secretsmanager_secret_version" "vendor_external_id" {
  secret_id     = aws_secretsmanager_secret.vendor_external_id.id
  secret_string = random_uuid.external_id.result
}

module "vendor_access" {
  source      = "..."
  external_id = random_uuid.external_id.result
  # ...
}
```

Share the `external_id` value with the vendor out-of-band (not in code, not in docs). The vendor configures their service to present it on every `AssumeRole` call.

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `role_name` | string | required | IAM role name |
| `trusted_account_id` | string | required | Trusted account ID |
| `trusted_principal_arn` | string | required | Specific principal ARN in the trusted account |
| `external_id` | string | required | Shared secret for confused-deputy protection |
| `policy_arns` | list(string) | `[]` | Managed policy ARNs to attach |
| `inline_policies` | map(string) | `{}` | Inline policies (name -> JSON) |
| `max_session_seconds` | number | `3600` | Max session duration (900-43200) |
| `description` | string | `""` | Role description |
| `iam_path` | string | `"/"` | IAM path prefix |
| `tags` | map(string) | `{}` | Resource tags |

## Outputs

| Name | Description |
|------|-------------|
| `role_arn` | ARN of the created role |
| `role_name` | Name of the created role |

## Security notes

- `ExternalId` is `sensitive = true` in this module. It will not appear in plan output.
- Scope `trusted_principal_arn` as narrowly as possible (specific role ARN, not `arn:aws:iam::account:root`).
- Set `max_session_seconds` to the minimum needed for your use case. Default is 3600 (1 hour).
- Audit `AssumeRole` calls in CloudTrail — every successful assumption will include the `ExternalId` in the event record for verification.
