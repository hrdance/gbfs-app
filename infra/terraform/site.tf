# The site: a private S3 bucket behind CloudFront, which reads it with signed
# requests (origin access control). A CloudFront function redirects the other
# addresses to gbfs.harry.dance.

# --- Bucket ----------------------------------------------------------------

resource "aws_s3_bucket" "site" {
  bucket = local.bucket_name

  lifecycle {
    prevent_destroy = true # the site's files; deleting would take the site down
  }
}

resource "aws_s3_bucket_public_access_block" "site" {
  bucket                  = aws_s3_bucket.site.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "site" {
  bucket = aws_s3_bucket.site.id
  rule {
    object_ownership = "BucketOwnerEnforced" # ACLs off: access is only via the policy below
  }
}

data "aws_iam_policy_document" "site" {
  statement {
    sid       = "AllowCloudFrontRead"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.site.arn}/*"]
    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.site.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "site" {
  bucket     = aws_s3_bucket.site.id
  policy     = data.aws_iam_policy_document.site.json
  depends_on = [aws_s3_bucket_public_access_block.site]
}

# --- CloudFront ------------------------------------------------------------

resource "aws_cloudfront_origin_access_control" "site" {
  name                              = "www-harry-dance-s3"
  description                       = "gbfs-app site bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_function" "host_redirect" {
  name    = "gbfs-host-redirect"
  comment = "Redirect harry.dance and www to gbfs.harry.dance (302)"
  runtime = "cloudfront-js-2.0"
  publish = true
  code    = file("${path.module}/functions/host-redirect.js")
}

data "aws_cloudfront_cache_policy" "optimized" {
  name = "Managed-CachingOptimized"
}

# HSTS (one year), nosniff, X-Frame-Options: SAMEORIGIN, strict referrer policy
data "aws_cloudfront_response_headers_policy" "security" {
  name = "Managed-SecurityHeadersPolicy"
}

locals {
  # Historical ID from when the origin was the S3 website endpoint. It's only
  # a label, kept so the distribution didn't need changing on import.
  origin_id = "www.harry.dance.s3-website.eu-west-2.amazonaws.com"
}

resource "aws_cloudfront_distribution" "site" {
  enabled             = true
  is_ipv6_enabled     = true
  http_version        = "http2"
  aliases             = concat(local.redirected, [local.domain])
  default_root_object = "index.html"
  price_class         = "PriceClass_All"

  origin {
    origin_id                = local.origin_id
    domain_name              = aws_s3_bucket.site.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.site.id
    connection_attempts      = 3
    connection_timeout       = 10
    # No s3_origin_config: with origin access control there's no legacy
    # access identity to set, and an empty one shows as a change on every plan.
  }

  default_cache_behavior {
    target_origin_id           = local.origin_id
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    cache_policy_id            = data.aws_cloudfront_cache_policy.optimized.id
    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.security.id
    compress                   = true

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.host_redirect.arn
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = data.aws_acm_certificate.wildcard.arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }
}
