terraform {
  required_version = ">= 1.3"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

data "aws_iam_policy_document" "assume_role" {
  statement {
    sid     = "AllowCrossAccountAssume"
    effect  = "Allow"

    principals {
      type        = "AWS"
      identifiers = [var.trusted_principal_arn]
    }

    actions = ["sts:AssumeRole"]

    # ExternalId closes the confused-deputy vulnerability.
    #
    # Without it: any principal that can call sts:AssumeRole for *any* role in
    # your account could be tricked by a malicious third party into assuming
    # YOUR role on their behalf (confused deputy). ExternalId acts as a
    # shared secret that only your caller knows — the attacker cannot forge it.
    condition {
      test     = "StringEquals"
      variable = "sts:ExternalId"
      values   = [var.external_id]
    }
  }
}

resource "aws_iam_role" "this" {
  name                 = var.role_name
  path                 = var.iam_path
  description          = var.description
  max_session_duration = var.max_session_seconds
  assume_role_policy   = data.aws_iam_policy_document.assume_role.json
  tags                 = var.tags
}

resource "aws_iam_role_policy_attachment" "managed" {
  for_each   = toset(var.policy_arns)
  role       = aws_iam_role.this.name
  policy_arn = each.value
}

resource "aws_iam_role_policy" "inline" {
  for_each = var.inline_policies
  name     = each.key
  role     = aws_iam_role.this.id
  policy   = each.value
}
