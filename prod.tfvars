region              = "us-east-2"
alb_name            = "mirth-prod-alb"
vpc_id              = "vpc-zzzzzzzz"
public_subnets      = ["subnet-eeeeeeee", "subnet-ffffffff"]
acm_certificate_arn = "arn:aws:acm:us-east-2:123456789012:certificate/prod-cert-arn"
mirth_instance_id   = "i-zzzzzzzzzzzzzzzz"
log_bucket_name     = "mirth-prod-alb-logs"