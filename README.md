# AWS Landing Zone with Terraform

A Terraform baseline for a **single AWS account** in `eu-west-1`. Work in progress.

## What is here

| Part | Creates |
|---|---|
| `bootstrap/` | S3 bucket (versioned, KMS-encrypted, public access blocked) and a DynamoDB lock table for Terraform state |
| `modules/networking/` | VPC, two public and two private subnets, internet gateway, one NAT gateway, route tables |
| `modules/security/` | GuardDuty, a multi-region CloudTrail, AWS Config recorder and three Config rules |
| `environments/management/` | Calls the networking and security modules |

## Known limits

- `environments/management` has no `backend` block yet, so its state is stored locally, not in the bucket.
- CloudTrail and Config are set to write their logs to the state bucket. They need a bucket of their own.
- There is one NAT gateway, so private subnets depend on a single availability zone.
- The bucket name and AWS profile are hardcoded.

## Run it

Needs Terraform 1.7 or later and an AWS CLI profile named `landing-zone-mgmt`. Change the bucket name in `bootstrap/main.tf` and `environments/management/main.tf` first.

**This creates billable resources**, including a NAT gateway and GuardDuty.

```bash
cd bootstrap
terraform init
terraform apply

cd ../environments/management
terraform init
terraform plan
terraform apply
```

## Roadmap

- [ ] Use the S3 backend for environment state
- [ ] Separate log bucket
- [ ] IAM module
- [ ] CI checks with GitHub Actions and OIDC
- [ ] Multi-account setup with AWS Organizations, OUs and SCPs
- [ ] Drift detection
