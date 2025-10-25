region              = "us-east-2"
alb_name            = "mirth-uat-alb"
vpc_id              = "vpc-yyyyyyyy"
public_subnets      = ["subnet-cccccccc", "subnet-dddddddd"]
acm_certificate_arn = "arn:aws:acm:us-east-2:123456789012:certificate/uat-cert-arn"
mirth_instance_id   = "i-yyyyyyyyyyyyyyyyy"
log_bucket_name     = "mirth-uat-alb-logs"