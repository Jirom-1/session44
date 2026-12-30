terraform {
  required_version = ">= 1.10" # S3 native state locking (use_lockfile)

  backend "s3" {
    bucket       = "team44-tf-state"
    key          = "session44/terraform.tfstate"
    region       = "eu-west-2" # the bucket's region, not the provider's
    profile      = "jisinmi"
    encrypt      = true
    use_lockfile = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.80, < 7.0"
    }
  }
}

# CloudFront and the certificates it uses live in us-east-1.
provider "aws" {
  region  = "us-east-1"
  profile = var.aws_profile
}
