terraform {
  required_version = ">= 1.3"
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0" }
  }
}

provider "aws" {
  region = "us-east-1"
}

# Download your IdP's SAML metadata XML and save it as okta-metadata.xml
# (or onelogin-metadata.xml, etc.) alongside this file.

module "saml_federation" {
  source = "../../modules/multi-account-saml-federation"

  saml_provider_name     = "okta"
  saml_metadata_document = file("${path.module}/okta-metadata.xml")
  account_id             = data.aws_caller_identity.current.account_id

  roles = {
    "engineering-readonly" = {
      description  = "Read-only access for engineering staff"
      policy_arns  = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    }
    "engineering-admin" = {
      description         = "Admin access for senior engineering staff"
      policy_arns         = ["arn:aws:iam::aws:policy/AdministratorAccess"]
      max_session_seconds = 7200
    }
    "data-analyst" = {
      description  = "Athena + Glue + S3 read access for data analysts"
      policy_arns  = [
        "arn:aws:iam::aws:policy/AmazonAthenaFullAccess",
        "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess",
      ]
    }
  }

  tags = {
    ManagedBy = "terraform"
    Module    = "multi-account-saml-federation"
  }
}

data "aws_caller_identity" "current" {}

output "saml_provider_arn" { value = module.saml_federation.saml_provider_arn }
output "role_arns"         { value = module.saml_federation.role_arns }
