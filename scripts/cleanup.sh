#!/bin/bash
# scripts/cleanup.sh — Mandatory FinOps cleanup before closing an AWS Academy session
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_ROOT/terraform"
MODE="$(terraform output -raw deployment_mode 2>/dev/null || true)"
if [ -n "${1:-}" ]; then
  TFVARS_FILE="$1"
elif [ "$MODE" = "sandbox" ]; then
  TFVARS_FILE="sandbox.tfvars"
else
  TFVARS_FILE="eks.tfvars"
fi

echo "=== [1/6] Deleting Kubernetes Services (LoadBalancer) in 'retail' ==="
kubectl delete svc --all -n retail --ignore-not-found=true || true
kubectl delete -f "$PROJECT_ROOT/k8s/crashloop-test.yaml" --ignore-not-found=true || true
helm uninstall retail -n retail || true

echo "=== [2/6] Uninstalling kube-prometheus-stack Helm release in 'monitoring' ==="
helm uninstall monitoring -n monitoring || true

echo "=== [3/6] Deleting PersistentVolumeClaims in 'monitoring' and 'retail' ==="
kubectl delete pvc --all -n monitoring --ignore-not-found=true || true
kubectl delete pvc --all -n retail --ignore-not-found=true || true

echo "=== [4/6] Running Terraform Destroy ($TFVARS_FILE) ==="
terraform destroy -var-file="$TFVARS_FILE" -auto-approve

echo "=== [5/6] CLI Verification of Cleanup ==="
aws ec2 describe-instances --filters "Name=tag:Project,Values=shopops" "Name=instance-state-name,Values=pending,running,stopping,stopped" --query 'Reservations[*].Instances[*].[InstanceId,State.Name]' --output table || true
aws elb describe-load-balancers --query 'LoadBalancerDescriptions[?starts_with(LoadBalancerName, `shopops`)].LoadBalancerName' --output text || true
aws eks describe-cluster --name eks-shopops >/dev/null 2>&1 && echo "WARN: EKS cluster still exists" || echo "EKS cluster eks-shopops: gone"
aws s3 ls | grep shopops-incidents || echo "No shopops-incidents bucket remaining."

echo "=== [6/6] FinOps Cleanup Complete ==="
