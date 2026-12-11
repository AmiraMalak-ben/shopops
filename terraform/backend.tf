terraform {
  backend "s3" {
    bucket = "shopops-tfstate-714453143766"
    key    = "shopops/terraform.tfstate"
    region = "us-east-1"
  }
}