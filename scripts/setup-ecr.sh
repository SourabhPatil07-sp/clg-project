#!/bin/bash
# AWS ECR Setup Script
# Usage: bash scripts/setup-ecr.sh

set -e

: "${AWS_ACCOUNT_ID:?Set AWS_ACCOUNT_ID in your shell environment}"
: "${AWS_REGION:?Set AWS_REGION in your shell environment}"
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

echo "🔧 Setting up AWS ECR repositories..."

for repository in calcify-ai/backend calcify-ai/frontend; do
    if aws ecr describe-repositories \
        --repository-names "${repository}" \
        --region "${AWS_REGION}" >/dev/null 2>&1; then
        echo "Repository already exists: ${repository}"
    else
        echo "Creating repository: ${repository}"
        aws ecr create-repository \
            --repository-name "${repository}" \
            --region "${AWS_REGION}" \
            --image-scanning-configuration scanOnPush=true \
            --image-tag-mutability IMMUTABLE
    fi
done

echo "✅ ECR repositories created successfully!"
echo "   Backend:  ${ECR_REGISTRY}/calcify-ai/backend"
echo "   Frontend: ${ECR_REGISTRY}/calcify-ai/frontend"
