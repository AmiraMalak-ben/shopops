#!/bin/bash
# Map LabRole to system:masters so Jenkins (LabInstanceProfile) can run kubectl.
# Required because LabRole is also the EKS node IAM role, which blocks Access Entries of type STANDARD.
set -euo pipefail

CLUSTER="${1:?usage: grant-eks-admin.sh <cluster> <region> <lab-role-arn>}"
REGION="${2:?region}"
export ROLE_ARN="${3:?LabRole ARN}"

aws eks update-kubeconfig --name "$CLUSTER" --region "$REGION"

python3 - <<'PY'
import json
import os
import subprocess

role_arn = os.environ["ROLE_ARN"]
if "/role/" in role_arn:
    prefix, name = role_arn.split("/role/", 1)
    role_arn = f"{prefix}/role/{name.split('/')[-1]}"

snippet = (
    f"- rolearn: {role_arn}\n"
    "  username: shopops-admin\n"
    "  groups:\n"
    "    - system:masters\n"
)

try:
    raw = subprocess.check_output(
        ["kubectl", "-n", "kube-system", "get", "cm", "aws-auth", "-o", "json"],
        stderr=subprocess.DEVNULL,
    )
    cm = json.loads(raw)
except subprocess.CalledProcessError:
    cm = {
        "apiVersion": "v1",
        "kind": "ConfigMap",
        "metadata": {"name": "aws-auth", "namespace": "kube-system"},
        "data": {},
    }

map_roles = (cm.get("data") or {}).get("mapRoles") or ""
if "shopops-admin" not in map_roles:
    map_roles = (map_roles.rstrip() + "\n" + snippet).strip() + "\n"
    cm.setdefault("data", {})["mapRoles"] = map_roles
    subprocess.run(
        ["kubectl", "apply", "-f", "-"],
        input=json.dumps(cm),
        text=True,
        check=True,
    )
    print("aws-auth updated with LabRole cluster-admin mapping")
else:
    print("aws-auth already contains shopops-admin mapping")
PY

kubectl create clusterrolebinding shopops-labrole-admin \
  --clusterrole=cluster-admin \
  --user=shopops-admin \
  --dry-run=client -o yaml | kubectl apply -f -

echo "LabRole mapped to Kubernetes cluster-admin on ${CLUSTER}"
