region   = "us-east-2"
alb_name = "mirth-dev-alb"
# Replace with your own VPC ID
vpc_id = "vpc-xxxxxxxx"
# Replace with your public subnet IDs
public_subnets = ["subnet-aaaaaaaa", "subnet-bbbbbbbb"]
# Replace with your ACM certificate ARN for the dev domain
acm_certificate_arn = "arn:aws:acm:us-east-2:123456789012:certificate/dev-cert-arn"
# Replace with the EC2 instance ID running the dev Mirth server
mirth_instance_id = "i-xxxxxxxxxxxxxxxxx"
log_bucket_name   = "mirth-dev-alb-logs"