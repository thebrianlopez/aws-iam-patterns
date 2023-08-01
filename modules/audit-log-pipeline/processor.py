"""
Audit log processor Lambda.

Triggered by SQS. Each message is an S3 event notification pointing to a
newly-written CloudTrail (or similar) log object. This function reads the
object, extracts events, and forwards them to the configured SIEM destination.

Extend the `process_record` function to add parsing, filtering, or enrichment
logic specific to your SIEM's expected format.
"""
import json
import logging
import os
import urllib.parse

import boto3

logger = logging.getLogger()
logger.setLevel(logging.INFO)

s3 = boto3.client("s3")
SIEM_DESTINATION_ARN = os.environ.get("SIEM_DESTINATION_ARN", "")


def handler(event: dict, context) -> dict:
    processed = 0
    failed = 0

    for record in event.get("Records", []):
        try:
            process_record(record)
            processed += 1
        except Exception:
            logger.exception("Failed to process record: %s", record.get("messageId"))
            failed += 1

    logger.info("Batch complete. processed=%d failed=%d", processed, failed)
    return {"processed": processed, "failed": failed}


def process_record(record: dict) -> None:
    body = json.loads(record["body"])

    for s3_event in body.get("Records", []):
        bucket = s3_event["s3"]["bucket"]["name"]
        key = urllib.parse.unquote_plus(s3_event["s3"]["object"]["key"])

        logger.info("Processing s3://%s/%s", bucket, key)

        response = s3.get_object(Bucket=bucket, Key=key)
        content = response["Body"].read()

        # CloudTrail logs are gzip-compressed JSON.
        # Other log sources may have different formats.
        events = extract_events(key, content)

        if SIEM_DESTINATION_ARN and events:
            forward_to_siem(events)


def extract_events(key: str, content: bytes) -> list[dict]:
    import gzip

    if key.endswith(".json.gz"):
        content = gzip.decompress(content)

    data = json.loads(content)

    # CloudTrail wraps events in a "Records" array.
    if "Records" in data:
        return data["Records"]

    # Treat as a single event if not wrapped.
    return [data]


def forward_to_siem(events: list[dict]) -> None:
    if not SIEM_DESTINATION_ARN:
        return

    # Adapt this to your SIEM destination type:
    # - Kinesis Firehose: use boto3 firehose client, put_record_batch
    # - SQS: use boto3 sqs client, send_message_batch
    # - HTTP endpoint: use urllib.request
    logger.info("Forwarding %d events to %s", len(events), SIEM_DESTINATION_ARN)
