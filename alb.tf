############################################
# Application Load Balancer (internet-facing)
############################################

# Variables (declared in variables.tf - see step 1.2)
# - vpc_id
# - public_subnet_ids (2+ public subnets recommended)
# - container_port (e.g., 8443)
# - acm_certificate_arn

# Security group for ALB: allow 443 from internet
resource "aws_security_group" "alb" {
  # SG names must not start with "sg-"; use a descriptive name instead
  # Use the pre-existing Mirth ALB security group name so Terraform won't
  # attempt to replace it. This avoids dependency violations during
  # destruction of the old SG while transitioning to the ECS ALB stack.
  name        = "mirth-alb-sg"
  description = "ALB SG allows 443 from internet"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Only expose HTTPS; port 80 ingress removed to enforce HTTPS-only

  egress {
    description = "All egress"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "mirth-alb-sg" }
}

# Internet-facing ALB
resource "aws_lb" "alb" {
  name               = "alb-mirth-ai"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids

  enable_deletion_protection = false

  tags = { Name = "alb-mirth-ai" }
}

# Target Group for ECS tasks (IP targets, path health check /hc)
resource "aws_lb_target_group" "app" {
  # When the container port changes, a new target group must be created.
  # Using a name_prefix allows AWS to generate a unique name for each
  # deployment, which avoids conflicts when replacing the target group.
  # create_before_destroy ensures the new target group is provisioned
  # before Terraform attempts to remove the old one, preventing
  # ResourceInUse errors if the listener still references the old TG.
  # Name prefix must be 6 characters or less. Use a short
  # prefix ("mirth-") so AWS can append a unique suffix.
  name_prefix = "mirth-"
  port        = var.container_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  lifecycle {
    create_before_destroy = true
  }

  health_check {
    enabled             = true
    # Use the variable for the path so different environments can override
    # this value.  The default in variables.tf is set to "/hc", but
    # terraform.tfvars in this repo now overrides it to "/health".
    path                = var.health_check_path
    # Accept any 2xx/3xx status so app updates don't fail health checks
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
    port                = "traffic-port"
    protocol            = "HTTP"
  }

  tags = {
    # Tag the target group with a stable Name that reflects the current
    # container port.  This aids in identification in the console even
    # though AWS assigns a unique suffix to the actual TG name.
    Name = "tg-mirth-${var.container_port}"
  }
}

# Listener 443 → TG
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-2016-08"
  certificate_arn   = var.acm_certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

# Removed HTTP listener. Only HTTPS listener is configured to enforce TLS.

output "alb_dns_name" { value = aws_lb.alb.dns_name }
output "alb_hosted_zone_id" { value = aws_lb.alb.zone_id }
output "alb_sg_id" { value = aws_security_group.alb.id }
output "tg_app_arn" { value = aws_lb_target_group.app.arn }
