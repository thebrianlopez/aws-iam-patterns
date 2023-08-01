output "bucket_arn" {
  description = "ARN of the audit log S3 bucket"
  value       = aws_s3_bucket.audit_logs.arn
}

output "bucket_name" {
  description = "Name of the audit log S3 bucket"
  value       = aws_s3_bucket.audit_logs.id
}

output "queue_arn" {
  description = "ARN of the SQS queue buffering S3 events"
  value       = aws_sqs_queue.audit_events.arn
}

output "queue_url" {
  description = "URL of the SQS queue"
  value       = aws_sqs_queue.audit_events.id
}

output "lambda_arn" {
  description = "ARN of the processor Lambda function"
  value       = aws_lambda_function.processor.arn
}
