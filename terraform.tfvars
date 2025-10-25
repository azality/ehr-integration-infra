# --- Core networking (must match variables.tf) ---
vpc_id             = "vpc-08ac2d44ffeb7aa68"
public_subnet_ids  = ["subnet-06a79364bc062f268", "subnet-0cf8628d17ef96cff"] # PUBLIC subnets for the ALB
private_subnet_ids = ["subnet-06a79364bc062f268", "subnet-0cf8628d17ef96cff"] # TEMP: reuse if these are actually private
# ^ If those two are private (NATed), keep them here and set public_subnet_ids to your real PUBLIC pair.
#   If they are public, you'll later want separate private subnets for ECS tasks.

# --- ALB / TLS ---
acm_certificate_arn = "arn:aws:acm:us-east-1:952035286718:certificate/92888bff-af69-4bd0-97f8-9583e8e2f37b"

# --- Image & service sizing ---
ecr_image         = "952035286718.dkr.ecr.us-east-1.amazonaws.com/ehr-integration-api-v2:fix-health5"
container_port    = 8000
desired_count     = 1
health_check_path = "/health"

# --- Will be filled AFTER you apply alb.tf and get this output ---
alb_sg_id = "sg-05e312e9094194b01"

assign_public_ip = true

# --- Extras your other *.tf files expect (leave as-is if used elsewhere) ---
budget_email         = "ops@mail.azality.com"
mirth_instance_id    = ""
