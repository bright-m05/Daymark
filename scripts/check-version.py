#!/usr/bin/env python3
"""Validate the stable release contract before an iOS build."""
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
project = (root / "project.yml").read_text()
version = re.search(r"^\s*MARKETING_VERSION:\s*['\"]?([^'\"\s]+)", project, re.M)
build = re.search(r"^\s*CURRENT_PROJECT_VERSION:\s*['\"]?([^'\"\s]+)", project, re.M)
number = r"(?:0|[1-9][0-9]*)"
if not version or not re.fullmatch(rf"{number}\.{number}\.{number}", version[1]):
    raise SystemExit("MARKETING_VERSION must be stable MAJOR.MINOR.PATCH without leading zeros")
if not build or not re.fullmatch(r"[1-9][0-9]*", build[1]):
    raise SystemExit("CURRENT_PROJECT_VERSION must be a positive integer")
latest = re.search(r"^## ([^\s]+)", (root / "CHANGELOG.md").read_text(), re.M)
if not latest or latest[1] != version[1]:
    raise SystemExit("The first CHANGELOG release must match MARKETING_VERSION")
print(f"Validated v{version[1]}, build {build[1]}")
