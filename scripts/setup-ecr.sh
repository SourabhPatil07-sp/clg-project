#!/bin/bash
# AWS ECR Setup Script
# Usage: bash scripts/setup-ecr.sh

set -e

: "${AWS_ACCOUNT_ID:?Set AWS_ACCOUNT_ID in your shell environment}"
: "${AWS_REGION:?Set AWS_REGION in your shell environment}"
ECR_REPOSITORY="${ECR_REPOSITORY:-demo-docker/docker-repo}"
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

echo "🔧 Setting up AWS ECR repositories..."

if aws ecr describe-repositories \
    --repository-names "${ECR_REPOSITORY}" \
    --region "${AWS_REGION}" >/dev/null 2>&1; then
    echo "Repository already exists: ${ECR_REPOSITORY}"
else
    echo "Creating repository: ${ECR_REPOSITORY}"
    aws ecr create-repository \
        --repository-name "${ECR_REPOSITORY}" \
        --region "${AWS_REGION}" \
        --image-scanning-configuration scanOnPush=true \
        --image-tag-mutability IMMUTABLE
fi

echo "✅ ECR repositories created successfully!"
echo "   Images:   ${ECR_REGISTRY}/${ECR_REPOSITORY}:backend-<build-number>"
echo "             ${ECR_REGISTRY}/${ECR_REPOSITORY}:frontend-<build-number>"
