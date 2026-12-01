# DNS records in the shared harry.dance zone pointing at this distribution.
#
# harry.dance and www.harry.dance only have A records (no AAAA), as they were
# originally set up; IPv6 visitors use gbfs.harry.dance. When a homepage takes
# over harry.dance, move those two records to the homepage's configuration.

resource "aws_route53_record" "app" {
  for_each = toset(["A", "AAAA"])
  zone_id  = data.aws_route53_zone.main.zone_id
  name     = local.domain
  type     = each.value

  alias {
    name                   = aws_cloudfront_distribution.site.domain_name
    zone_id                = aws_cloudfront_distribution.site.hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "redirected" {
  for_each = toset(local.redirected)
  zone_id  = data.aws_route53_zone.main.zone_id
  name     = each.value
  type     = "A"

  alias {
    name                   = aws_cloudfront_distribution.site.domain_name
    zone_id                = aws_cloudfront_distribution.site.hosted_zone_id
    evaluate_target_health = false
  }
}
