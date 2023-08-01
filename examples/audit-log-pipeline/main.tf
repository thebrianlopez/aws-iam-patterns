terraform {
  required_version = ">= 1.3"
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0" }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "audit_pipeline" {
  source = "../../modules/audit-log-pipeline"

  name_prefix          = "prod-audit"
  log_retention_days   = 90
  glacier_transition_days = 365

  # Set to your SIEM's SQS queue or Kinesis Firehose ARN.
  # Leave empty to only archive to S3.
  siem_destination_arn = ""

  tags = {
    ManagedBy   = "terraform"
    Environment = "production"
  }
}

# Point CloudTrail at the pipeline's bucket
resource "aws_cloudtrail" "main" {
  name                          = "main"
  s3_bucket_name                = module.audit_pipeline.bucket_name
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true
}

# CloudTrail requires a bucket policy allowing it to write
resource "aws_s3_bucket_policy" "cloudtrail" {
  bucket = module.audit_pipeline.bucket_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action   = "s3:GetBucketAcl"
        Resource = module.audit_pipeline.bucket_arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action   = "s3:PutObject"
        Resource = "${module.audit_pipeline.bucket_arn}/AWSLogs/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}

output "audit_bucket" { value = module.audit_pipeline.bucket_name }
output "audit_queue"  { value = module.audit_pipeline.queue_url }
