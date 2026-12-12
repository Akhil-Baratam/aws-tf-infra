# Remote state in S3 with native S3 locking (Terraform 1.10+).
# The bucket name is passed at init time so no account id lives in git:
#   terraform init -backend-config="bucket=$TF_STATE_BUCKET"
terraform {
  backend "s3" {
    key          = "platform/prod/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
