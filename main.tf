terraform {
  required_version = ">= 1.3.0"
  # Specify required providers here.  Including random ensures the lock file
  # contains a selection for the hashicorp/random provider, preventing
  # "no version selected" errors when random resources are used.
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

// removed duplicate aws provider (now in providers.tf)

# Create an S3 bucket for ALB access logs with a lifecycle rule
resource "aws_s3_bucket" "alb_logs" {
  bucket = var.log_bucket_name

  tags = {
    Name = var.log_bucket_name
  }
}

# Modern lifecycle configuration for S3 buckets (replaces deprecated lifecycle_rule)
resource "aws_s3_bucket_lifecycle_configuration" "alb_logs" {
  bucket = aws_s3_bucket.alb_logs.id

  # Define lifecycle rules for the ALB log bucket.  The AWS provider v5
  # requires a filter block (or a prefix inside a filter) for each rule.
  # Using an empty prefix in the filter applies the rule to all objects in
  # the bucket.  Without this block Terraform emits a warning about the
  # deprecated `prefix` argument.
  rule {
    id     = "expire_logs"
    status = "Enabled"

    filter {
      prefix = ""
    }

    expiration {
      days = 90
    }

    transition {
      days          = 30
      storage_class = "GLACIER_IR"
    }
  }
}

# The ALB security group is defined in alb.tf; removed duplicate definition here.

# The legacy Mirth EC2 security group has been removed; the service now runs on ECS.

# Removed legacy application load balancer definition. The new ALB is defined in alb.tf.

# Removed legacy Target Groups for Mirth services.

# Removed legacy target group attachments.

# Removed legacy HTTPS listener for old ALB.

# Removed legacy listener rules.
