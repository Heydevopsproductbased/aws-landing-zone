# AWS Landing Zone Automation with Terraform

> **Enterprise-grade, multi-account AWS foundation built with Terraform — deployed in `eu-west-1` (Ireland)**

[
[
[
[

***

## Overview

This project automates the creation of a secure, production-ready AWS Landing Zone using Terraform. It provisions a multi-account AWS environment following AWS Well-Architected Framework principles — covering networking, IAM, security, logging, and CI/CD automation.

Built to demonstrate enterprise cloud engineering skills relevant to Irish tech companies (Stripe, Workday, AWS, Mastercard, HubSpot).

***

## Architecture

```
AWS Organizations
│
├── Root
│   ├── Security OU
│   │   ├── Log Archive Account     ← centralised S3 logging
│   │   └── Audit Account           ← GuardDuty, Config, CloudTrail
│   │
│   ├── Workloads OU
│   │   ├── Development Account
│   │   ├── Test Account
│   │   └── Production Account
│   │
│   └── Shared Services OU
│       └── Management Account      ← Terraform state, CI/CD
│
└── Remote State
    ├── S3 Bucket (KMS encrypted, versioned)
    └── DynamoDB (state locking)
```

***

## What This Project Proves

| Skill | Implementation |
|---|---|
| Multi-account AWS design | AWS Organizations with OUs and SCPs |
| Infrastructure as Code | Terraform modules (reusable, versioned) |
| Security & governance | GuardDuty, Config rules, CloudTrail, KMS |
| Networking | VPC, public/private subnets, NAT Gateway, IGW |
| Identity & access | IAM roles, least-privilege, SSO/Identity Center |
| State management | Remote S3 backend with DynamoDB locking |
| CI/CD automation | GitHub Actions with OIDC (no stored keys) |
| Cost management | Mandatory tagging policy, cost allocation tags |
| Drift detection | Scheduled Terraform plan pipeline |

***

## Project Structure

```
aws-landing-zone/
├── bootstrap/                      # One-time: creates S3 backend + DynamoDB
│   └── main.tf
│
├── environments/
│   ├── management/                 # Management account resources
│   │   └── main.tf
│   ├── security/                   # Log Archive + Audit accounts
│   │   └── main.tf
│   └── workloads/                  # Dev / Test / Prod accounts
│       └── main.tf
│
├── modules/
│   ├── networking/                 # VPC, subnets, IGW, NAT, route tables
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── iam/                        # IAM roles, policies, Identity Center
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── security/                   # GuardDuty, Config, CloudTrail, Security Hub
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── logging/                    # Centralised S3 log bucket, KMS, lifecycle
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── tagging/                    # Tag policies, mandatory tag enforcement
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
│
├── .github/
│   └── workflows/
│       ├── terraform-ci.yml        # PR: fmt, validate, plan
│       └── drift-detection.yml     # Scheduled: daily drift check
│
├── .gitignore
└── README.md
```

***

## Modules

### Networking (`modules/networking`)

Creates a VPC with public and private subnets across two availability zones in `eu-west-1`.

| Resource | Details |
|---|---|
| VPC | Configurable CIDR, DNS enabled |
| Public Subnets | 2× AZs, IGW route |
| Private Subnets | 2× AZs, NAT Gateway route |
| Internet Gateway | Attached to VPC |
| NAT Gateway | High-availability egress for private subnets |
| Route Tables | Separate public/private routing |

**Usage:**
```hcl
module "networking" {
  source          = "../../modules/networking"
  environment     = "production"
  vpc_cidr        = "10.0.0.0/16"
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnets = ["10.0.10.0/24", "10.0.20.0/24"]
}
```

***

### IAM (`modules/iam`)

Provisions cross-account IAM roles with least-privilege and AWS IAM Identity Center (SSO) permission sets.

| Resource | Details |
|---|---|
| `TerraformDeployRole` | Cross-account assume role for CI/CD |
| `ReadOnlyRole` | Read-only access for Prod environment |
| `DeveloperRole` | Full access for Dev/Test environments |
| SSO Permission Sets | Pre-built sets mapped to AD groups |

***

### Security (`modules/security`)

Enables AWS-native security services across all accounts.

| Service | What it does |
|---|---|
| GuardDuty | Threat detection — ML-based anomaly alerts |
| AWS Config | Compliance rules — detects open SGs, unencrypted volumes |
| CloudTrail | Full API audit trail, multi-region, S3 + CloudWatch |
| Security Hub | Aggregated findings across all accounts |

***

### Logging (`modules/logging`)

Centralised logging infrastructure in the Log Archive account.

- S3 log bucket with KMS encryption (CMK)
- Bucket versioning enabled
- Public access fully blocked
- Lifecycle rules: archive to Glacier after 90 days, delete after 365 days

***

## Remote State Backend

Terraform state is stored remotely in S3 with encryption and locking:

```hcl
backend "s3" {
  bucket         = "landing-zone-tfstate-006116051426"
  key            = "management/terraform.tfstate"
  region         = "eu-west-1"
  dynamodb_table = "terraform-state-lock"
  encrypt        = true
  profile        = "landing-zone-mgmt"
}
```

| Feature | Implementation |
|---|---|
| Storage | S3 bucket in `eu-west-1` |
| Encryption | AWS KMS (SSE-KMS) |
| Versioning | Enabled — full state history |
| Public access | Fully blocked |
| State locking | DynamoDB table `terraform-state-lock` |
| Destroy protection | `prevent_destroy = true` lifecycle rule |

***

## CI/CD Pipeline

GitHub Actions runs on every PR and merge using OIDC authentication (no stored AWS keys).

```
Pull Request opened
  └── terraform fmt -check
  └── terraform validate
  └── tflint (linting)
  └── tfsec (security scanning)
  └── terraform plan (output posted as PR comment)

Merge to main
  └── terraform apply -auto-approve

Nightly (2am UTC)
  └── terraform plan -detailed-exitcode
  └── Alert on drift detected (exit code 2)
```

***

## Security Design Decisions

| Decision | Reason |
|---|---|
| OIDC for GitHub Actions | No long-lived AWS credentials stored in GitHub secrets |
| KMS CMK for S3 | Customer-managed keys give full rotation and audit control |
| `prevent_destroy` on state bucket | Prevents accidental destruction of critical infrastructure |
| SCPs at OU level | Preventive controls that override IAM — cannot be bypassed |
| Private subnets for workloads | Workload resources never have direct internet exposure |
| CloudTrail multi-region | Captures API calls from all regions, not just eu-west-1 |

***

## Getting Started

### Prerequisites

- AWS account with admin access
- [Terraform](https://www.terraform.io/downloads) v1.7+
- [AWS CLI v2](https://aws.amazon.com/cli/)
- Git + GitHub account

### 1. Configure AWS credentials

```bash
aws configure --profile landing-zone-mgmt
# Enter your Access Key, Secret Key, region: eu-west-1
```

### 2. Bootstrap the remote state

```bash
cd bootstrap/
terraform init
terraform apply
```

### 3. Initialise the management environment

```bash
cd environments/management/
terraform init
terraform plan
terraform apply
```

### 4. Deploy modules

```bash
# Each module is called from environments/management/main.tf
# Add module blocks and re-run terraform apply
```

***

## Tagging Strategy

All resources are tagged for cost allocation and governance:

| Tag Key | Example Value | Purpose |
|---|---|---|
| `Project` | `aws-landing-zone` | Cost allocation |
| `Environment` | `production` | Environment segregation |
| `Owner` | `terraform-admin` | Accountability |
| `ManagedBy` | `terraform` | IaC identification |
| `CostCentre` | `platform-engineering` | Chargeback |

***

## Tools Used

| Tool | Version | Purpose |
|---|---|---|
| Terraform | 1.7+ | IaC engine |
| AWS Provider | 5.x | AWS resource management |
| GitHub Actions | — | CI/CD automation |
| tfsec | Latest | Static security scanning |
| tflint | Latest | Terraform linting |
| AWS CLI | v2 | Local development |

***

## Status

> 🚧 **In Progress** — actively being built as a portfolio project

- [x] Bootstrap (S3 backend + DynamoDB locking)
- [x] Remote state with KMS encryption
- [x] Networking module (VPC, subnets, IGW)
- [ ] IAM module
- [ ] Security module (GuardDuty, Config, CloudTrail)
- [ ] Logging module
- [ ] CI/CD pipeline (GitHub Actions + OIDC)
- [ ] Drift detection

***

## Author

**Priyanka** — Cloud & DevOps Engineer
- Building: AWS Landing Zone Automation with Terraform
- Region: `eu-west-1` (Ireland)
- Target roles: Platform Engineer / Cloud Engineer / DevOps Engineer

***

## License

MIT — free to use, adapt, and build on.