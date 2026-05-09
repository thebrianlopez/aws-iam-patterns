# irsa

IAM Roles for Service Accounts (IRSA) -- scopes AWS permissions to a specific Kubernetes service account rather than to the entire EC2 node.

## Why IRSA exists

Without IRSA, every pod on a node inherits the node's IAM role via the EC2 instance metadata service (IMDS). A compromised pod can call `curl http://169.254.169.254/latest/meta-data/iam/security-credentials/` and retrieve credentials scoped to everything the node role can do -- typically S3, ECR, and more.

IRSA closes this by binding permissions at the pod level:

1. The EKS cluster has an OIDC provider that issues signed JWTs to pods
2. A pod's service account requests a token bound to its identity (`system:serviceaccount:namespace:name`)
3. The pod exchanges that token for STS credentials via `AssumeRoleWithWebIdentity`
4. The IAM trust policy enforces the exact namespace and service account name -- no other pod can assume the role

The result: `external-dns` can write Route53 records. `aws-load-balancer-controller` can manage ELBs. Neither can read S3. Neither can assume the other's role. The node role itself holds no application permissions.

## Trust policy mechanics

The trust policy enforces two `StringEquals` conditions:

```
aud = sts.amazonaws.com
sub = system:serviceaccount:<namespace>:<service-account-name>
```

`StringEquals` (not `StringLike`) is intentional. A wildcard on `sub` would allow any service account in the cluster to assume the role. Exact match means only the one SA you specify can exchange a token.

## Usage

```hcl
data "aws_eks_cluster" "this" {
  name = "prod"
}

module "external_dns_irsa" {
  source = "github.com/thebrianlopez/aws-iam-patterns//modules/irsa"

  role_name            = "external-dns"
  oidc_provider_arn    = aws_iam_openid_connect_provider.eks.arn
  oidc_provider_url    = trimprefix(data.aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://")
  namespace            = "external-dns"
  service_account_name = "external-dns"

  managed_policy_arns = ["arn:aws:iam::aws:policy/AmazonRoute53FullAccess"]

  tags = {
    workload = "external-dns"
    managed  = "terraform"
  }
}
```

Then annotate the Kubernetes service account:

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: external-dns
  namespace: external-dns
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::123456789012:role/external-dns
```

Or via Helm values (most controllers support this):

```yaml
serviceAccount:
  annotations:
    eks.amazonaws.com/role-arn: <module.external_dns_irsa.role_arn>
```

## Common workloads

| Workload | Namespace | Permissions needed |
|----------|-----------|-------------------|
| `external-dns` | `external-dns` | Route53 record writes |
| `aws-load-balancer-controller` | `kube-system` | ELB/ALB/NLB management |
| `cluster-autoscaler` | `kube-system` | EC2 autoscaling reads/writes |
| `cert-manager` | `cert-manager` | Route53 for DNS-01 challenges |
| `karpenter` | `karpenter` | EC2 fleet management |
| Application pods | `<app-ns>` | S3, SQS, Secrets Manager per service |

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `role_name` | string | -- | IAM role name |
| `oidc_provider_arn` | string | -- | EKS OIDC provider ARN |
| `oidc_provider_url` | string | -- | OIDC provider URL (no https://) |
| `namespace` | string | -- | Kubernetes namespace |
| `service_account_name` | string | -- | Kubernetes service account name |
| `managed_policy_arns` | list(string) | `[]` | Policies to attach |
| `inline_policy_json` | string | `null` | Inline policy for workload-specific permissions |
| `tags` | map(string) | `{}` | Resource tags |

## Outputs

| Name | Description |
|------|-------------|
| `role_arn` | Set as `eks.amazonaws.com/role-arn` annotation |
| `role_name` | IAM role name |
