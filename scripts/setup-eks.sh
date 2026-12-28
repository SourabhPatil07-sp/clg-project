#!/bin/bash
# EKS Cluster Setup Script
# Usage: bash scripts/setup-eks.sh

set -e

: "${AWS_REGION:?Set AWS_REGION in your shell environment}"
: "${EKS_CLUSTER_ROLE_ARN:?Set EKS_CLUSTER_ROLE_ARN in your shell environment}"
: "${EKS_SUBNET_IDS:?Set EKS_SUBNET_IDS to comma-separated subnet IDs}"
: "${EKS_VERSION:?Set EKS_VERSION to a Kubernetes version supported by EKS}"

CLUSTER_NAME="${EKS_CLUSTER_NAME:-calcify-Ai-cluster}"

echo "🔧 Setting up AWS EKS cluster..."

# Check if cluster exists
if aws eks describe-cluster \
    --name "${CLUSTER_NAME}" \
    --region "${AWS_REGION}" \
    --query 'cluster.status' \
    --output text >/dev/null; then
    echo "✅ Cluster already exists: ${CLUSTER_NAME}"
else
    echo "📦 Creating EKS cluster..."
    aws eks create-cluster \
        --name "${CLUSTER_NAME}" \
        --version "${EKS_VERSION}" \
        --role-arn "${EKS_CLUSTER_ROLE_ARN}" \
        --resources-vpc-config "subnetIds=${EKS_SUBNET_IDS}" \
        --region "${AWS_REGION}"
    
    echo "⏳ Waiting for cluster to be active..."
    aws eks wait cluster-active --name "${CLUSTER_NAME}" --region "${AWS_REGION}"
fi

# Configure kubectl
echo "⚙️  Configuring kubectl..."
aws eks update-kubeconfig --name "${CLUSTER_NAME}" --region "${AWS_REGION}"

# Create namespace
echo "📝 Creating calcify-ai namespace..."
kubectl create namespace calcify-ai --dry-run=client -o yaml | kubectl apply -f -

echo "✅ EKS cluster configured successfully!"
echo "   Cluster: ${CLUSTER_NAME}"
echo "   Region: ${AWS_REGION}"
echo ""
echo "Next steps:"
echo "1. Add node groups to the cluster"
echo "2. Set up IAM roles for service accounts"
echo "3. Configure secrets management"
