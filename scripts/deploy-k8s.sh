#!/bin/bash
# scripts/deploy-k8s.sh — Deploy Retail Store Microservices, Prometheus/Grafana, Alerts, and HPA
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
MODE="${1:-sandbox}"

cd "$PROJECT_ROOT"

echo "=== [1/6] Updating umbrella Helm chart dependencies ==="
helm dependency update src/app/chart

echo "=== [2/6] Deploying 5 Retail Store Microservices in 'retail' namespace ==="
kubectl create namespace retail --dry-run=client -o yaml | kubectl apply -f -
if [ "$MODE" = "sandbox" ]; then
  helm upgrade --install retail ./src/app/chart \
    --namespace retail \
    -f k8s/values-shopops.yaml \
    -f k8s/values-sandbox.yaml \
    --wait --timeout 8m
else
  kubectl apply -f k8s/storageclass-gp3.yaml
  helm upgrade --install retail ./src/app/chart \
    --namespace retail \
    -f k8s/values-shopops.yaml \
    --wait --timeout 8m
fi

echo "=== [3/6] Generating unified Kubernetes manifest dist/kubernetes.yaml ==="
mkdir -p dist
if [ "$MODE" = "sandbox" ]; then
  helm template retail ./src/app/chart --namespace retail -f k8s/values-shopops.yaml -f k8s/values-sandbox.yaml > dist/kubernetes.yaml
else
  helm template retail ./src/app/chart --namespace retail -f k8s/values-shopops.yaml > dist/kubernetes.yaml
fi

echo "=== [4/6] Installing kube-prometheus-stack in 'monitoring' namespace ==="
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts --force-update
helm repo update
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

if [ "$MODE" = "sandbox" ]; then
  helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
    --namespace monitoring \
    -f k8s/monitoring-values.yaml \
    --set grafana.persistence.storageClassName=local-path \
    --set prometheus.prometheusSpec.storageSpec.volumeClaimTemplate.spec.storageClassName=local-path \
    --wait --timeout 8m
else
  helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
    --namespace monitoring \
    -f k8s/monitoring-values.yaml \
    --wait --timeout 8m
fi

echo "=== [5/6] Ensuring metrics-server is available for HPA ==="
if ! kubectl top nodes >/dev/null 2>&1; then
  helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server --force-update
  helm upgrade --install metrics-server metrics-server/metrics-server \
    --namespace kube-system \
    --set args[0]=--kubelet-insecure-tls \
    --wait --timeout 3m || true
fi

echo "=== [6/6] Applying PrometheusRule alerts and UI HorizontalPodAutoscaler ==="
kubectl apply -f k8s/prometheus-alert-rule.yaml
kubectl apply -f k8s/hpa-ui.yaml

echo "=== Deployment Complete ==="
kubectl get pods -n retail
kubectl get pods -n monitoring
kubectl get hpa -n retail
