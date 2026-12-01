# gbfs-app hosting: https://gbfs.harry.dance (harry.dance and www.harry.dance
# redirect there for now).
#
# These resources were first created by hand and then imported (imports.tf),
# so some names are historical, e.g. the bucket is called www.harry.dance.
#
# Shared resources are only read here, never managed: the harry.dance Route 53
# zone, the *.harry.dance certificate and the GitHub OIDC provider. Other
# projects in the account use them too.
#
# Usage:
#   cd infra/terraform
#   terraform init
#   terraform plan -out tfplan
#   terraform apply tfplan

terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # The account's shared state bucket (created by w40k-sim's bootstrap).
  backend "s3" {
    bucket       = "w40k-sim-tfstate-339435132390"
    key          = "gbfs-app/terraform.tfstate"
    region       = "eu-west-2"
    use_lockfile = true
  }
}

provider "aws" {
  region = "eu-west-2"
  default_tags {
    tags = { project = "gbfs-app", managed-by = "terraform" }
  }
}

# CloudFront certificates live in us-east-1, whatever region the site is in.
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

locals {
  domain      = "gbfs.harry.dance"                 # the app's address
  redirected  = ["harry.dance", "www.harry.dance"] # sent to local.domain for now
  zone        = "harry.dance"
  bucket_name = "www.harry.dance" # historical name; renaming means a new bucket
  github_repo = "hrdance/gbfs-app"
}

data "aws_caller_identity" "current" {}

data "aws_route53_zone" "main" {
  name = local.zone
}

data "aws_acm_certificate" "wildcard" {
  provider    = aws.us_east_1
  domain      = local.zone # covers harry.dance and *.harry.dance
  statuses    = ["ISSUED"]
  most_recent = true
}

output "url" {
  value = "https://${local.domain}"
}

output "distribution_id" {
  value = aws_cloudfront_distribution.site.id
}

output "bucket" {
  value = aws_s3_bucket.site.bucket
}

output "deploy_role_arn" {
  value = aws_iam_role.deploy.arn
}
