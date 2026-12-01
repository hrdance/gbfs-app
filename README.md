# GBFS Viewer

This site is for me to play around with JS and React, it uses Manchester's Beryl Bikes GBFS feed to show available bikes for hire in Manchester.

Live at https://gbfs.harry.dance (harry.dance and www.harry.dance redirect there for now).

## Hosting

- **Code** deploys automatically: every push to `main` builds the app and
  uploads it to S3 (`.github/workflows/main.yml`), signing in to AWS with
  GitHub's OIDC token. Pull requests get a build check (`ci.yml`).
- **Infrastructure** (private S3 bucket, CloudFront, the redirect function,
  DNS records, the deploy role) is in Terraform in `infra/terraform`. Apply
  changes by hand:

  ```powershell
  cd infra/terraform
  terraform init
  terraform plan -out tfplan
  terraform apply tfplan
  ```