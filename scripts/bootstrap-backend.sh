#!/bin/bash
# Étape 1 — Initialisation & FinOps (Learner Lab)
# Vérifie LabRole, crée le bucket S3 d'état Terraform, la table de lock DynamoDB,
# et un budget d'alerte de 10 USD.
set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"
ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
STATE_BUCKET="${STATE_BUCKET:-shopops-tfstate-${ACCOUNT}}"
LOCK_TABLE="${LOCK_TABLE:-shopops-tfstate-lock}"

echo "=== Caller identity ==="
aws sts get-caller-identity

echo "=== Vérification LabRole ==="
aws iam get-role --role-name LabRole

echo "=== Bucket S3 d'état Terraform: $STATE_BUCKET ==="
if aws s3api head-bucket --bucket "$STATE_BUCKET" 2>/dev/null; then
  echo "Bucket already exists"
else
  aws s3api create-bucket --bucket "$STATE_BUCKET" --region "$REGION"
fi
aws s3api put-bucket-versioning --bucket "$STATE_BUCKET" \
  --versioning-configuration Status=Enabled
aws s3api put-public-access-block --bucket "$STATE_BUCKET" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

echo "=== Table DynamoDB de lock: $LOCK_TABLE ==="
if aws dynamodb describe-table --table-name "$LOCK_TABLE" --region "$REGION" >/dev/null 2>&1; then
  echo "Lock table already exists"
else
  aws dynamodb create-table \
    --table-name "$LOCK_TABLE" \
    --attribute-definitions AttributeName=LockID,AttributeType=S \
    --key-schema AttributeName=LockID,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --region "$REGION" || echo "WARN: lock table not created (IAM deny). Terraform backend lock stays optional."
fi

echo "=== Budget d'alerte 10 USD ==="
if aws budgets describe-budget --account-id "$ACCOUNT" --budget-name shopops-monthly-10usd >/dev/null 2>&1; then
  echo "Budget already exists"
else
  aws budgets create-budget --account-id "$ACCOUNT" --budget "{
    \"BudgetName\": \"shopops-monthly-10usd\",
    \"BudgetLimit\": {\"Amount\": \"10\", \"Unit\": \"USD\"},
    \"TimeUnit\": \"MONTHLY\",
    \"BudgetType\": \"COST\"
  }" || echo "WARN: budget not created (often denied in AWS Academy Sandbox)."
fi

echo "=== Étape 1 terminée ==="
echo "Mettez à jour terraform/backend.tf si le nom du bucket diffère:"
echo "  bucket         = \"$STATE_BUCKET\""
echo "  dynamodb_table = \"$LOCK_TABLE\""
