#!/usr/bin/env bash
# Copy the temporary credentials of your Bedrock profile into the fork's repository secrets, so the
# "E2E tests by Claude" workflow can call Claude on Amazon Bedrock. For a proof of concept without an
# IAM user key. The credentials last about an hour: run this right before labelling PRs `ai-e2e`.
#
#   ai/refresh-bedrock-secrets.sh [--profile bedrock] [--repo owner/name]
#
# Needs the AWS CLI, jq and gh. Values go straight from the AWS CLI to gh; nothing is printed.
set -euo pipefail

profile=bedrock repo=leotseng-suse/security-ui-exts
while [ $# -gt 0 ]; do
  case "$1" in
    --profile) profile=$2; shift 2 ;;
    --repo)    repo=$2; shift 2 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *)         echo "unknown option: $1" >&2; exit 64 ;;
  esac
done

creds=$(aws configure export-credentials --profile "$profile" --format process) \
  || { echo "Could not read credentials. Try: bedrock login && bedrock doctor" >&2; exit 1; }

for pair in AWS_ACCESS_KEY_ID:.AccessKeyId AWS_SECRET_ACCESS_KEY:.SecretAccessKey AWS_SESSION_TOKEN:.SessionToken; do
  jq -er "${pair#*:}" <<<"$creds" | gh secret set "${pair%%:*}" -R "$repo" >/dev/null
done

echo "Updated AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY and AWS_SESSION_TOKEN in $repo."
echo "Valid until: $(jq -r '.Expiration // "unknown"' <<<"$creds")"
