############################################
# Global / Region (informational only)
############################################
variable "region" {
  description = "Deployment region (informational; provider is pinned to us-east-1)"
  type        = string
  default     = "us-east-1"
}

############################################
# Networking / ALB
############################################
variable "alb_name" {
  description = "Name of the Application Load Balancer"
  type        = string
  default     = "alb-mirth-ai"
}

variable "vpc_id" {
  description = "ID of the VPC for ALB and ECS"
  type        = string
}

# Public subnets (ALB lives here)
variable "public_subnet_ids" {
  description = "List of PUBLIC subnet IDs for the ALB"
  type        = list(string)
}

# Private subnets (ECS tasks live here; require NAT for pulls/outbound)
variable "private_subnet_ids" {
  description = "List of PRIVATE subnet IDs for ECS tasks"
  type        = list(string)
}

variable "assign_public_ip" {
  description = "Whether ECS tasks should be assigned public IPs (true when tasks run in public subnets without NAT)"
  type        = bool
  default     = true
}

variable "acm_certificate_arn" {
  description = "ARN of the ACM certificate for the ALB HTTPS listener (must be us-east-1)"
  type        = string
  default     = "arn:aws:acm:us-east-1:952035286718:certificate/92888bff-af69-4bd0-97f8-9583e8e2f37b"
}

# S3 logs (optional; you have a deprecation warning to modernize later)
variable "log_bucket_name" {
  description = "S3 bucket for ALB access logs (same region as the ALB)"
  type        = string
  default     = "mirth-alb-logs-952035286718-us-east-1"
}

############################################
# ECS / Service
############################################
# Use one consistent name; this matches prior guidance
variable "ecr_image" {
  description = "ECR image URI (repo:tag) for the middleware container"
  type        = string
  # Example:
  # default = "952035286718.dkr.ecr.us-east-1.amazonaws.com/ehr-integration-api-v2:latest"
}

variable "container_port" {
  description = "Container port the service listens on"
  type        = number
  default     = 8443
}

variable "desired_count" {
  description = "Number of ECS Fargate tasks"
  type        = number
  default     = 1
}

variable "health_check_path" {
  description = "HTTP path used by the ALB and container health checks"
  type        = string
  default     = "/hc"
}

# ALB -> ECS ingress rule uses this SG id (created by alb.tf and passed in tfvars)
variable "alb_sg_id" {
  description = "Security Group ID of the ALB (source for ECS ingress)"
  type        = string
}

############################################
# Legacy / Compatibility (not used by ECS path)
############################################
variable "mirth_instance_id" {
  description = "LEGACY: EC2 instance ID for old attachments (unused in ECS/Fargate path)"
  type        = string
  default     = ""
}
