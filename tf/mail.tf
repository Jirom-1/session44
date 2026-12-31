# Says which servers may send email for the domain. Without it, mail sent from
# Google Workspace is more likely to be marked as spam.
#
# Only one SPF record is allowed per name: add new senders to this one. The
# same text also sits in the zone under "@.jisinmi.com", where it does nothing.
resource "aws_route53_record" "spf" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = var.domain
  type    = "TXT"
  records = ["v=spf1 include:_spf.google.com ~all"]
  ttl     = 300
}
