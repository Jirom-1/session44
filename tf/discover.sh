#!/usr/bin/env bash
# Finds the live session44 resources in AWS and writes:
#   terraform.tfvars  - settings copied from the live resources, so the import matches
#   imports.tf        - import blocks for every resource that exists
# It only reads from AWS; it changes nothing.
#
# Usage: ./discover.sh [aws-profile]      (default profile: jisinmi)
set -euo pipefail

PROFILE="${1:-jisinmi}"
DOMAIN="jisinmi.com"
SUB="session44.jisinmi.com"
FUNCTION_NAME="session44-window"

cd "$(dirname "$0")"

awsq() { command aws --profile "$PROFILE" --region us-east-1 "$@"; }
none() { [[ -z "${1:-}" || "$1" == "None" || "$1" == "null" ]]; }
lower() { echo "$1" | tr '[:upper:]' '[:lower:]'; }
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

echo "== Checking AWS login (profile: $PROFILE)"
awsq sts get-caller-identity --query Arn --output text

# ---------- Hosted zone ----------
ZONE_ID=$(awsq route53 list-hosted-zones-by-name --dns-name "$DOMAIN" \
  --query "HostedZones[?Name=='$DOMAIN.'].Id | [0]" --output text | sed 's|/hostedzone/||')
none "$ZONE_ID" && { echo "Hosted zone for $DOMAIN not found."; exit 1; }
echo "== Hosted zone: $ZONE_ID"

record_ttl() { # name type -> prints TTL (or "alias"), empty if record missing
  awsq route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" \
    --start-record-name "$1" --start-record-type "$2" \
    --query "ResourceRecordSets[?Name=='$1.' && Type=='$2'] | [0].[TTL || 'alias']" --output text 2>/dev/null \
    | head -n1 || true
}

# ---------- Distribution ----------
DIST_ID=$(awsq cloudfront list-distributions \
  --query "DistributionList.Items[?contains(Aliases.Items || \`[]\`, '$SUB')].Id | [0]" --output text)

if none "$DIST_ID"; then
  # Fall back to whatever the A record points at.
  TARGET=$(awsq route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" \
    --query "ResourceRecordSets[?Name=='$SUB.' && Type=='A'].AliasTarget.DNSName | [0]" --output text)
  TARGET="${TARGET%.}"
  if ! none "$TARGET"; then
    DIST_ID=$(awsq cloudfront list-distributions \
      --query "DistributionList.Items[?DomainName=='$(lower "$TARGET")'].Id | [0]" --output text)
    none "$DIST_ID" || echo "   (found through the A record; $SUB is missing from its alternate domain names - apply will add it)"
  fi
fi
none "$DIST_ID" && DIST_ID=""

ORIGIN_ID="jisinmi.com"; ORIGIN_DOMAIN="jisinmi.com"
CACHE_POLICY="658327ea-f89d-4fab-a63d-7e88639e58f6"
DCOMMENT=""; PRICE="PriceClass_All"; HTTPV="http2"; IPV6="true"; ROOTOBJ=""; MINTLS="TLSv1.2_2021"
DIST_CERT=""

if [[ -n "$DIST_ID" ]]; then
  echo "== Distribution: $DIST_ID"
  q() { command aws --profile "$PROFILE" cloudfront get-distribution-config --id "$DIST_ID" --query "DistributionConfig.$1" --output text; }

  v=$(q "DefaultCacheBehavior.TargetOriginId");      none "$v" || ORIGIN_ID="$v"
  v=$(q "Origins.Items[?Id=='$ORIGIN_ID'].DomainName | [0]"); none "$v" || ORIGIN_DOMAIN="$v"
  v=$(q "DefaultCacheBehavior.CachePolicyId");        none "$v" || CACHE_POLICY="$v"
  v=$(q "Comment");                                   none "$v" || DCOMMENT="$v"
  v=$(q "PriceClass");                                none "$v" || PRICE="$v"
  v=$(q "HttpVersion");                               none "$v" || HTTPV="$v"
  v=$(q "IsIPV6Enabled");                             none "$v" || IPV6=$(lower "$v")
  v=$(q "DefaultRootObject");                         none "$v" || ROOTOBJ="$v"
  v=$(q "ViewerCertificate.MinimumProtocolVersion");  none "$v" || MINTLS="$v"
  v=$(q "ViewerCertificate.ACMCertificateArn");       none "$v" || DIST_CERT="$v"
else
  echo "== No distribution found for $SUB - Terraform will create one."
fi

# ---------- Certificate ----------
CERT_ARN=""
if [[ -n "$DIST_CERT" ]]; then
  d=$(awsq acm describe-certificate --certificate-arn "$DIST_CERT" --query Certificate.DomainName --output text 2>/dev/null || true)
  if [[ "$d" == "$SUB" ]]; then CERT_ARN="$DIST_CERT"
  else echo "   The distribution uses a certificate for '$d', not $SUB. That causes the SSL error; apply will fix it."; fi
fi
if [[ -z "$CERT_ARN" ]]; then
  v=$(awsq acm list-certificates --query "CertificateSummaryList[?DomainName=='$SUB'].CertificateArn | [0]" --output text)
  none "$v" || CERT_ARN="$v"
fi

VNAME=""; VTTL="300"
if [[ -n "$CERT_ARN" ]]; then
  echo "== Certificate: $CERT_ARN"
  VNAME=$(awsq acm describe-certificate --certificate-arn "$CERT_ARN" \
    --query "Certificate.DomainValidationOptions[0].ResourceRecord.Name" --output text)
  VNAME=$(lower "${VNAME%.}")
  t=$(record_ttl "$VNAME" CNAME)
  if none "$t" || [[ -z "$t" ]]; then VNAME=""; else VTTL="$t"; fi
else
  echo "== No certificate for $SUB - Terraform will request and validate a new one."
fi

# ---------- Function ----------
FUNC_EXISTS=0; FCOMMENT=""
if fc=$(awsq cloudfront describe-function --name "$FUNCTION_NAME" \
      --query "FunctionSummary.FunctionConfig.Comment" --output text 2>/dev/null); then
  FUNC_EXISTS=1; none "$fc" || FCOMMENT="$fc"
  echo "== Function: $FUNCTION_NAME"
else
  echo "== Function $FUNCTION_NAME not found - Terraform will create it."
fi

# ---------- DNS records ----------
A_TTL=$(record_ttl "$SUB" A)
AAAA_TTL=$(record_ttl "$SUB" AAAA)

# ---------- Write terraform.tfvars ----------
cat > terraform.tfvars <<TFVARS
# Written by discover.sh on $(date -u +%Y-%m-%dT%H:%M:%SZ) from the live resources.
aws_profile              = "$(esc "$PROFILE")"
function_name            = "$(esc "$FUNCTION_NAME")"
function_comment         = "$(esc "$FCOMMENT")"
origin_id                = "$(esc "$ORIGIN_ID")"
origin_domain            = "$(esc "$ORIGIN_DOMAIN")"
cache_policy_id          = "$(esc "$CACHE_POLICY")"
distribution_comment     = "$(esc "$DCOMMENT")"
price_class              = "$(esc "$PRICE")"
http_version             = "$(esc "$HTTPV")"
ipv6_enabled             = $IPV6
default_root_object      = "$(esc "$ROOTOBJ")"
minimum_protocol_version = "$(esc "$MINTLS")"
validation_ttl           = $VTTL
TFVARS

# ---------- Write imports.tf ----------
{
  echo "# Written by discover.sh. Safe to delete after the first successful terraform apply."
  if [[ "$FUNC_EXISTS" == 1 ]]; then
    printf '\nimport {\n  to = aws_cloudfront_function.redirect\n  id = "%s"\n}\n' "$FUNCTION_NAME"
  fi
  if [[ -n "$CERT_ARN" ]]; then
    printf '\nimport {\n  to = aws_acm_certificate.session44\n  id = "%s"\n}\n' "$CERT_ARN"
  fi
  if [[ -n "$VNAME" ]]; then
    printf '\nimport {\n  to = aws_route53_record.cert_validation["%s"]\n  id = "%s_%s_CNAME"\n}\n' "$SUB" "$ZONE_ID" "$VNAME"
  fi
  if [[ -n "$DIST_ID" ]]; then
    printf '\nimport {\n  to = aws_cloudfront_distribution.session44\n  id = "%s"\n}\n' "$DIST_ID"
  fi
  if [[ -n "$A_TTL" ]] && ! none "$A_TTL"; then
    printf '\nimport {\n  to = aws_route53_record.a\n  id = "%s_%s_A"\n}\n' "$ZONE_ID" "$SUB"
  fi
  if [[ "$IPV6" == "true" && -n "$AAAA_TTL" ]] && ! none "$AAAA_TTL"; then
    printf '\nimport {\n  to = aws_route53_record.aaaa[0]\n  id = "%s_%s_AAAA"\n}\n' "$ZONE_ID" "$SUB"
  fi
} > imports.tf

echo
echo "== Wrote terraform.tfvars and imports.tf:"
{ grep -c '^import' imports.tf || true; } | xargs -I{} echo "   {} resource(s) to import"

# ---------- Leftovers (not managed here) ----------
echo
echo "== Not managed by this Terraform. Review and delete anything that's no longer used:"
echo "-- S3 buckets:"
awsq s3api list-buckets --query "Buckets[].Name" --output text | tr '\t' '\n' | sed 's/^/   /'
echo "-- CloudFront origin access controls:"
awsq cloudfront list-origin-access-controls --query "OriginAccessControlList.Items[].[Id,Name]" --output text | sed 's/^/   /'
echo "-- Other CloudFront distributions:"
awsq cloudfront list-distributions --query "DistributionList.Items[?Id!='$DIST_ID'].[Id,DomainName,join(',',Aliases.Items || \`[]\`),Enabled]" --output text | sed 's/^/   /'
echo "-- Other ACM certificates (us-east-1):"
awsq acm list-certificates --query "CertificateSummaryList[?DomainName!='$SUB'].[DomainName,CertificateArn]" --output text | sed 's/^/   /'
echo
echo "Next: terraform init && terraform plan"
