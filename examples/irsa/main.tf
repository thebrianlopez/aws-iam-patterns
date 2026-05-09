terraform {
  required_version = ">= 1.3"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# Fetch the EKS cluster's OIDC issuer URL
data "aws_eks_cluster" "this" {
  name = var.cluster_name
}

# The OIDC provider must already exist for the cluster.
# Create it once per cluster:
#   eksctl utils associate-iam-oidc-provider --cluster <name> --approve
# Or via Terraform:
#   resource "aws_iam_openid_connect_provider" "eks" { ... }
data "aws_iam_openid_connect_provider" "eks" {
  url = data.aws_eks_cluster.this.identity[0].oidc[0].issuer
}

locals {
  oidc_url = trimprefix(data.aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://")
}

# external-dns: writes Route53 records from Ingress/Service annotations
module "external_dns" {
  source = "../../modules/irsa"

  role_name            = "${var.cluster_name}-external-dns"
  oidc_provider_arn    = data.aws_iam_openid_connect_provider.eks.arn
  oidc_provider_url    = local.oidc_url
  namespace            = "external-dns"
  service_account_name = "external-dns"

  managed_policy_arns = ["arn:aws:iam::aws:policy/AmazonRoute53FullAccess"]

  tags = local.tags
}

# aws-load-balancer-controller: provisions ALBs from Ingress resources
module "alb_controller" {
  source = "../../modules/irsa"

  role_name            = "${var.cluster_name}-alb-controller"
  oidc_provider_arn    = data.aws_iam_openid_connect_provider.eks.arn
  oidc_provider_url    = local.oidc_url
  namespace            = "kube-system"
  service_account_name = "aws-load-balancer-controller"

  # The ALB controller policy is large -- AWS publishes it as a managed policy
  # or you can download the JSON from the controller release page.
  managed_policy_arns = [aws_iam_policy.alb_controller.arn]

  tags = local.tags
}

# Minimal placeholder -- the real policy JSON is published by the controller project
resource "aws_iam_policy" "alb_controller" {
  name        = "${var.cluster_name}-alb-controller"
  description = "IAM policy for AWS Load Balancer Controller"
  policy      = file("${path.module}/alb-controller-policy.json")
}

locals {
  tags = {
    cluster = var.cluster_name
    managed = "terraform"
  }
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name."
}

output "external_dns_role_arn" {
  value = module.external_dns.role_arn
}

output "alb_controller_role_arn" {
  value = module.alb_controller.role_arn
}
