terraform {
  required_version = ">= 1.10" # S3 native state locking (use_lockfile)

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
