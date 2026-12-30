# Written by discover.sh. Safe to delete after the first successful terraform apply.

import {
  to = aws_acm_certificate.session44
  id = "arn:aws:acm:us-east-1:935297230760:certificate/e9f50844-7b28-445e-a382-1f06b6a3a3c3"
}

import {
  to = aws_route53_record.cert_validation["session44.jisinmi.com"]
  id = "Z05323352XC7B6GJY0KVX__78feb3778108db695249dc802f892e07.session44.jisinmi.com_CNAME"
}

import {
  to = aws_cloudfront_distribution.session44
  id = "E2NTYN93GP2D5"
}

import {
  to = aws_route53_record.a
  id = "Z05323352XC7B6GJY0KVX_session44.jisinmi.com_A"
}

import {
  to = aws_cloudfront_function.redirect
  id = "session44-window"
}

import {
  to = aws_cloudfront_origin_access_control.s3
  id = "E3F0LP6BILJS74"
}
