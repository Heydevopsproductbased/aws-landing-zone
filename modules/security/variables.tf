variable "environment" {
  description = "Environment name"
  type        = string
  default     = "management"
}

variable "account_id" {
  description = "AWS Account ID"
  type        = string
}

variable "cloudtrail_bucket_name" {
  description = "S3 bucket name for CloudTrail logs"
  type        = string
}