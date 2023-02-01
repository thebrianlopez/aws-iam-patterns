terraform {
  required_version = ">= 1.3"
  required_providers {
    aws    = { source = "hashicorp/aws", version = ">= 5.0" }
    random = { source = "hashicorp/random", version = ">= 3.0" }
  }
}

provider "aws" {
  region = "us-east-1"
}

# Generate a random ExternalId. Store this in Secrets Manager and share it
# with the vendor out-of-band. Never commit the actual value to source control.
resource "random_uuid" "external_id" {}

resource "aws_secretsmanager_secret" "external_id" {
  name = "vendor/example-vendor/external-id"
}

resource "aws_secretsmanager_secret_version" "external_id" {
  secret_id     = aws_secretsmanager_secret.external_id.id
  secret_string = random_uuid.external_id.result
}

module "vendor_access" {
  source = "../../modules/cross-account-assume-role"

  role_name             = "example-vendor-integration"
  trusted_account_id    = "123456789012"
  trusted_principal_arn = "arn:aws:iam::123456789012:role/vendor-service-role"
  external_id           = random_uuid.external_id.result

  description = "Grants example-vendor read access to the data bucket for ingestion"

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

output "role_arn" {
  value       = module.vendor_access.role_arn
  description = "Share this ARN with the vendor alongside the ExternalId from Secrets Manager"
}
