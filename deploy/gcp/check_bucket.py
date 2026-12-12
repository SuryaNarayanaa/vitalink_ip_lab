"""Validate raw Cloud Storage metadata before a VitaLink release."""
import json
import sys

bucket = json.load(sys.stdin)
access = bucket.get("iamConfiguration") or {}
checks = {
    "unexpected project": str(bucket.get("projectNumber")) == "455291217215",
    "unexpected location": (bucket.get("location") or "").lower() == "europe-west1",
    "public access prevention required": access.get("publicAccessPrevention") == "enforced",
    "uniform access required": (access.get("uniformBucketLevelAccess") or {}).get("enabled") is True,
    "soft delete conflicts with permanent purge": int(
        (bucket.get("softDeletePolicy") or {}).get("retentionDurationSeconds", 0)
    ) == 0,
    "retention policy conflicts with purge": not bucket.get("retentionPolicy"),
    "default event hold conflicts with purge": not bucket.get("defaultEventBasedHold"),
}
errors = [message for message, passed in checks.items() if not passed]
if errors:
    sys.exit(", ".join(errors))
