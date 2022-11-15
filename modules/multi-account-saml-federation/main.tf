terraform {
  required_version = ">= 1.3"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

resource "aws_iam_saml_provider" "this" {
  name                   = var.saml_provider_name
  saml_metadata_document = var.saml_metadata_document
  tags                   = var.tags
}

resource "aws_iam_role" "saml_roles" {
  for_each = var.roles

  name        = each.key
  path        = var.iam_path
  description = each.value.description

  max_session_duration = each.value.max_session_seconds

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_saml_provider.this.arn
        }
        Action = [
          "sts:AssumeRoleWithSAML",
          "sts:TagSession"
        ]
        Condition = {
          StringEquals = {
            "SAML:aud" = "https://signin.aws.amazon.com/saml"
          }
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "saml_role_policies" {
  for_each = {
    for combo in flatten([
      for role_name, role_config in var.roles : [
        for policy_arn in role_config.policy_arns : {
          key        = "${role_name}:${policy_arn}"
          role_name  = role_name
          policy_arn = policy_arn
        }
      ]
    ]) : combo.key => combo
  }

  role       = aws_iam_role.saml_roles[each.value.role_name].name
  policy_arn = each.value.policy_arn
}
