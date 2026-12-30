terraform {
  backend "s3" {
    bucket       = "team44-tf-state"
    key          = "session44/terraform.tfstate"
    region       = "eu-west-2" # the bucket's region, not the provider's
    profile      = "jisinmi"
    encrypt      = true
    use_lockfile = true
  }
}
