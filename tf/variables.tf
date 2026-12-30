variable "aws_profile" {
  description = "AWS CLI profile to use (set up with `aws login --profile <name>`)."
  type        = string
  default     = "jisinmi"
}

variable "domain" {
  description = "Hosted zone that holds the subdomain. The zone itself is NOT managed here."
  type        = string
  default     = "jisinmi.com"
}

variable "subdomain" {
  type    = string
  default = "session44.jisinmi.com"
}

variable "redirect_target" {
  description = "Where every request to the subdomain is sent."
  type        = string
  default     = "https://jisinmi.com/"
}

# ---- Values discover.sh reads from the live distribution, so the import matches ----

variable "function_name" {
  type    = string
  default = "session44-window"
}

variable "function_comment" {
  type    = string
  default = ""
}

variable "origin_id" {
  type    = string
  default = "session-44-935297230760-eu-west-2-an.s3.eu-west-2.amazonaws.com-mwjig23lrq5"
}

variable "origin_domain" {
  type    = string
  default = "session-44-935297230760-eu-west-2-an.s3.eu-west-2.amazonaws.com"
}

variable "cache_policy_id" {
  description = "Defaults to the AWS managed CachingOptimized policy."
  type        = string
  default     = "658327ea-f89d-4fab-a63d-7e88639e58f6"
}

variable "distribution_comment" {
  type    = string
  default = ""
}

variable "price_class" {
  type    = string
  default = "PriceClass_All"
}

variable "http_version" {
  type    = string
  default = "http2"
}

variable "ipv6_enabled" {
  type    = bool
  default = true
}

variable "default_root_object" {
  type    = string
  default = ""
}

variable "minimum_protocol_version" {
  type    = string
  default = "TLSv1.2_2021"
}

variable "validation_ttl" {
  type    = number
  default = 300
}

variable "origin_access_control_name" {
  type    = string
  default = "oac-session-44-935297230760-eu-west-2-an.s3.eu-west--mwjkg4qqt3n"
}

variable "web_acl_arn" {
  description = "WAF web ACL that CloudFront created for the distribution. Referenced only, not managed here."
  type        = string
  default     = "arn:aws:wafv2:us-east-1:935297230760:global/webacl/CreatedByCloudFront-68f1ef22/4f91574e-195d-4c82-ab96-38ebda57fba5"
}
