output "distribution_id" {
  value = aws_cloudfront_distribution.session44.id
}

output "distribution_domain" {
  value = aws_cloudfront_distribution.session44.domain_name
}

output "url" {
  value = "https://${var.subdomain}/"
}
