# Remplacez allowed_cidr par VOTRE IP publique/32 avant terraform apply.
deployment_mode = "eks"
aws_region      = "us-east-1"
cluster_name    = "eks-shopops"
eks_version     = "1.35"
allowed_cidr    = "105.111.10.32/32"
github_repo_url = "https://github.com/AmiraMalak-ben/shopops.git"
