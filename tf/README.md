# session44.jisinmi.com (Terraform)

Redirects every request on `session44.jisinmi.com` (including `/setlist.pdf`) to `https://jisinmi.com/`.

## What's managed here

| Resource | Terraform address |
|---|---|
| CloudFront Function `session44-window` (the 302 redirect) | `aws_cloudfront_function.redirect` |
| ACM certificate for session44.jisinmi.com (us-east-1) | `aws_acm_certificate.session44` |
| Its DNS validation CNAME | `aws_route53_record.cert_validation` |
| CloudFront distribution | `aws_cloudfront_distribution.session44` |
| Origin access control for the old S3 origin | `aws_cloudfront_origin_access_control.s3` |
| Route 53 A alias record for `session44` | `aws_route53_record.a` |
| SPF record for `jisinmi.com` (lets Google send its email) | `aws_route53_record.spf` |

**Not managed:** the `jisinmi.com` hosted zone and its other records (Google
Workspace, Lovable) and the WAF web ACL (referenced by ARN).

## Usage

The existing resources are already imported into the remote state.

```bash
aws login
tofu init -backend-config="profile=default"
tofu plan      # expect: No changes
```

## State

State is stored in S3: `s3://team44-tf-state/session44/terraform.tfstate`
(eu-west-2), with S3 native locking (needs OpenTofu or Terraform 1.10+).

The backend in `backend.tf` uses the `jisinmi` AWS profile. To use another one,
run `tofu init -backend-config="profile=<name>"`.

## Changing the redirect

Edit `redirect_target` in `variables.tf` (or `terraform.tfvars`), remove the
`ignore_changes = [publish]` block from the function in `main.tf` so the new code
is published, and run `tofu apply`.
