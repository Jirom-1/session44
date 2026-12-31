# The jisinmi.com zone also holds the Google Workspace and Lovable records,
# so the zone itself is only read here, never managed.
data "aws_route53_zone" "main" {
  name         = var.domain
  private_zone = false
}

# ---------------- Redirect function ----------------

# Sends every request on the subdomain to the main site, with a 302 (temporary)
# so the subdomain can be reused later.
resource "aws_cloudfront_function" "redirect" {
  name    = var.function_name
  runtime = "cloudfront-js-2.0"
  comment = var.function_comment
  publish = true
  code    = trimsuffix(templatefile("${path.module}/functions/redirect.js.tftpl", { target = var.redirect_target }), "\n")

  # AWS doesn't report this flag, so an imported function always shows a diff.
  # Remove this block when you change the redirect, or the new code won't go live.
  lifecycle {
    ignore_changes = [publish]
  }
}

# ---------------- Certificate ----------------

resource "aws_acm_certificate" "session44" {
  domain_name       = var.subdomain
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

locals {
  dvo = { for o in aws_acm_certificate.session44.domain_validation_options : o.domain_name => o }
}

resource "aws_route53_record" "cert_validation" {
  for_each = toset([var.subdomain])

  zone_id = data.aws_route53_zone.main.zone_id
  name    = local.dvo[each.key].resource_record_name
  type    = local.dvo[each.key].resource_record_type
  records = [local.dvo[each.key].resource_record_value]
  ttl     = var.validation_ttl
}

# ---------------- CloudFront distribution ----------------

resource "aws_cloudfront_origin_access_control" "s3" {
  name                              = var.origin_access_control_name
  description                       = "Created by CloudFront"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "session44" {
  enabled             = true
  comment             = var.distribution_comment
  aliases             = [var.subdomain]
  price_class         = var.price_class
  http_version        = var.http_version
  is_ipv6_enabled     = var.ipv6_enabled
  default_root_object = var.default_root_object
  web_acl_id          = var.web_acl_arn

  tags = {
    Name = "session-44"
  }

  # Never actually contacted: the function answers every request first.
  # CloudFront just requires an origin. This S3 bucket no longer exists.
  origin {
    origin_id                = var.origin_id
    domain_name              = var.origin_domain
    origin_access_control_id = aws_cloudfront_origin_access_control.s3.id
  }

  default_cache_behavior {
    target_origin_id       = var.origin_id
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    cache_policy_id        = var.cache_policy_id
    compress               = true

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.redirect.arn
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate.session44.arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = var.minimum_protocol_version
  }
}

# ---------------- DNS ----------------

resource "aws_route53_record" "a" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = var.subdomain
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.session44.domain_name
    zone_id                = aws_cloudfront_distribution.session44.hosted_zone_id
    evaluate_target_health = false
  }
}
