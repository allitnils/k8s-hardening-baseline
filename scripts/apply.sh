#!/usr/bin/env bash
# apply.sh — idempotent policy application with optional dry-run and enforce mode
set -euo pipefail

DRY_RUN=false
ENFORCE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --dry-run)  DRY_RUN=true  ;;
    --enforce)  ENFORCE=true  ;;
    *) echo "Unknown flag: $1" && exit 1 ;;
  esac
  shift
done

KUBECTL_FLAGS=""
if $DRY_RUN; then
  KUBECTL_FLAGS="--dry-run=client"
  echo "=== DRY RUN MODE — no changes will be applied ==="
fi

echo "Applying Kyverno policies..."
for dir in policies/kyverno/*/; do
  echo "  → $dir"
  kubectl apply -f "$dir" $KUBECTL_FLAGS
done

echo "Applying network policies..."
kubectl apply -f policies/network/ $KUBECTL_FLAGS

if $ENFORCE; then
  echo "Switching all policies to Enforce mode..."
  for file in $(find policies/kyverno -name "*.yaml"); do
    kubectl patch clusterpolicy \
      "$(yq '.metadata.name' "$file")" \
      --type=merge \
      -p '{"spec":{"validationFailureAction":"Enforce"}}' \
      $KUBECTL_FLAGS
  done
fi

echo ""
echo "Done."
if $DRY_RUN; then
  echo "Re-run without --dry-run to apply changes."
fi
