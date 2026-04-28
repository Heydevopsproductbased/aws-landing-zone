terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.7"
}

provider "aws" {
  region  = "eu-west-1"
  profile = "landing-zone-mgmt"
}

# Test resource — confirms Terraform can talk to your account
data "aws_caller_identity" "current" {}

output "account_id" {
  value = data.aws_caller_identity.current.account_id
}

module "networking" {
  source          = "../../modules/networking"
  environment     = "management"
  vpc_cidr        = "10.0.0.0/16"
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnets = ["10.0.10.0/24", "10.0.20.0/24"]
}
module "security" {
  source = "../../modules/security"

  environment            = "management"
  account_id             = data.aws_caller_identity.current.account_id
  cloudtrail_bucket_name = "landing-zone-tfstate-006116051426"
}