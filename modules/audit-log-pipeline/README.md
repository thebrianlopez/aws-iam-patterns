# audit-log-pipeline

Event-driven pipeline that ingests CloudTrail (or any S3-delivered audit logs) and forwards processed events to a SIEM or downstream log aggregator.

## Architecture

```
CloudTrail / VPC Flow Logs / etc.
         |
         v
     S3 bucket  (encrypted, versioned, lifecycle to Glacier)
         |
    S3 event notification
         |
         v
     SQS queue  (buffers events, decouples ingestion from processing)
         |
   Lambda trigger (batch_size=10)
         |
         v
  processor Lambda  (extracts events, forwards to SIEM)
         |
         v
  SIEM / Kinesis / SQS (your destination)
```

S3 -> SQS -> Lambda is the standard pattern for this workload:
- S3 cannot trigger Lambda directly with the delivery guarantees you need at volume.
- SQS provides backpressure, retry, and dead-letter semantics between ingestion and processing.
- Lambda's event source mapping handles the polling loop and concurrency automatically.

## Usage

```hcl
module "audit_pipeline" {
  source = "github.com/thebrianlopez/aws-iam-patterns//modules/audit-log-pipeline"

  name_prefix          = "prod-audit"
  log_retention_days   = 90
  siem_destination_arn = "arn:aws:sqs:us-east-1:123456789012:siem-ingest"

  tags = {
    ManagedBy   = "terraform"
    Environment = "production"
  }
}

# Point CloudTrail at the module's bucket
resource "aws_cloudtrail" "main" {
  name                          = "main"
  s3_bucket_name                = module.audit_pipeline.bucket_name
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true
}
```

## Extending the processor

`processor.py` is bundled with the Lambda. Edit the `process_record` function to:
- Parse non-CloudTrail log formats
- Filter events by event type, user agent, or source IP
- Enrich events with account metadata before forwarding
- Support additional SIEM destination types (Kinesis Firehose, HTTP endpoints)

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `name_prefix` | string | required | Prefix for all resource names |
| `log_retention_days` | number | `90` | Days before S3 lifecycle transition |
| `glacier_transition_days` | number | `365` | Days before Glacier transition |
| `siem_destination_arn` | string | `""` | Forwarding destination ARN |
| `lambda_runtime` | string | `"python3.12"` | Lambda runtime |
| `lambda_memory_mb` | number | `256` | Lambda memory (MB) |
| `lambda_timeout_seconds` | number | `60` | Lambda timeout |
| `enable_versioning` | bool | `true` | S3 versioning |
| `kms_key_arn` | string | `""` | KMS key for SSE (AES256 if empty) |
| `tags` | map(string) | `{}` | Resource tags |

## Outputs

| Name | Description |
|------|-------------|
| `bucket_arn` | Audit log bucket ARN |
| `bucket_name` | Audit log bucket name |
| `queue_arn` | SQS queue ARN |
| `queue_url` | SQS queue URL |
| `lambda_arn` | Processor Lambda ARN |
