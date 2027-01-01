#!/usr/bin/env python3
"""Fail CI on untriaged High/Medium Slither findings.

The audit-lab intentionally contains vulnerable teaching fixtures. Findings whose
entire source location is under src/vulnerable/ are explicitly allowlisted here;
those fixtures must never be deployed or funded.
"""
import json
import sys
from pathlib import Path

report_path = Path(sys.argv[1] if len(sys.argv) > 1 else "slither-report.json")
if not report_path.is_file():
    raise SystemExit(f"Slither report missing: {report_path}")

data = json.loads(report_path.read_text(encoding="utf-8"))
detectors = data.get("results", {}).get("detectors")
if detectors is None:
    raise SystemExit("Slither report has no results.detectors field; refusing to pass")

blocking = []
for finding in detectors:
    impact = str(finding.get("impact", "Informational")).lower()
    if impact not in {"high", "medium"}:
        continue
    elements = finding.get("elements", [])
    paths = [
        str(element.get("source_mapping", {}).get("filename_relative", ""))
        for element in elements
    ]
    intentional_fixture_only = bool(paths) and all(
        path.replace("\\", "/").startswith("src/vulnerable/") for path in paths
    )
    if intentional_fixture_only:
        continue
    check = finding.get("check", "unknown")
    description = finding.get("description", "")
    # The hook intentionally reads only sqrtPriceX96 and tick from getSlot0;
    # protocol-fee and LP-fee tuple members are not used by its estimator.
    intentional_slot0_partial_read = (
        check == "unused-return"
        and "VolatilityFeeHook._afterSwap" in description
        and "poolManager.getSlot0" in description
    )
    if intentional_slot0_partial_read:
        continue
    blocking.append((impact, check, description))

if blocking:
    for impact, check, description in blocking:
        print(f"BLOCKING {impact.upper()} [{check}]: {description}")
    raise SystemExit(f"CI blocked: {len(blocking)} untriaged High/Medium Slither finding(s)")

print("Slither severity gate passed: no untriaged High/Medium findings.")
