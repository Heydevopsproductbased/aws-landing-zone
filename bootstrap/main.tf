provider "aws" {
  region  = "eu-west-1"
  profile = "landing-zone-mgmt"
}

resource "aws_s3_bucket" "tfstate" {
  bucket = "landing-zone-tfstate-006116051426"

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Project     = "aws-landing-zone"
    Environment = "management"
    Owner       = "terraform-admin"
  }
}

resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket                  = aws_s3_bucket.tfstate.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_dynamodb_table" "tfstate_lock" {
  name         = "terraform-state-lock"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    Project = "aws-landing-zone"
  }
}

output "state_bucket" {
  value = aws_s3_bucket.tfstate.bucket
}