# Create the bucket/table first: ./scripts/bootstrap-backend.sh
terraform {
  backend "s3" {
    bucket  = "shopops-tfstate-092942940327"
    key     = "shopops/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
    # Uncomment after bootstrap-backend.sh succeeds on Learner Lab:
    # dynamodb_table = "shopops-tfstate-lock"
  }
}
