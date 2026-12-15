#!/usr/bin/env bash
# Checks the repository can be released and prints the version: VERSION holds x.y.z, each number below 1000
# (app/build.gradle.kts derives the Android version code from it).
set -euo pipefail
cd "$(dirname "$0")/../.."

version="$(tr -d '[:space:]' < VERSION)"
if [[ ! "$version" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
  echo "VERSION must contain x.y.z with numbers below 1000, got '$version'" >&2
  exit 1
fi

echo "$version"
