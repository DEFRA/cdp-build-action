#!/usr/bin/env bash
set -euo pipefail

if output=$(aws ecr describe-images --repository-name "${IMAGE_NAME}" --image-ids imageTag="${TAG}" 2>&1); then
  echo "${TAG} is already in ECR, keeping the git tag"
  exit 0
fi

if ! grep -q ImageNotFoundException <<<"${output}"; then
  echo "::warning::Could not check ECR for ${TAG}, keeping the git tag: ${output}"
  exit 0
fi

curl --fail-with-body -sS -X DELETE \
  -H "Authorization: token ${GITHUB_TOKEN}" \
  "${GITHUB_API_URL}/repos/${GITHUB_REPOSITORY}/git/refs/tags/${TAG}"
