#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "==> Checking repository Bicep files..."
BICEP_FILES=$(find infra -name '*.bicep' | sort)
PARAM_FILES=$(find infra -name '*.bicepparam' | sort)

echo "Found $(echo "$BICEP_FILES" | wc -l | tr -d ' ') Bicep files and $(echo "$PARAM_FILES" | wc -l | tr -d ' ') parameter files."

if command -v az >/dev/null 2>&1 && az bicep version >/dev/null 2>&1; then
  echo "==> Running 'az bicep build' on all Bicep templates..."
  for file in $BICEP_FILES; do
    echo "  -> Validating $file"
    az bicep build --file "$file" --stdout >/dev/null
  done
  echo "==> All Bicep templates compiled successfully."
elif command -v bicep >/dev/null 2>&1; then
  echo "==> Running 'bicep build' on all Bicep templates..."
  for file in $BICEP_FILES; do
    echo "  -> Validating $file"
    bicep build "$file" --stdout >/dev/null
  done
  echo "==> All Bicep templates compiled successfully."
else
  echo "WARN: Neither 'az bicep' nor 'bicep' CLI is installed; skipping compilation check."
fi
