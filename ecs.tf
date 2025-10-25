############################################
# ECS Cluster, Task and Service definitions
############################################

data "aws_caller_identity" "me" {}

data "aws_region" "current" {}

## CloudWatch log group for ECS task logs
resource "aws_cloudwatch_log_group" "ecs" {
  # Create a uniquely named log group each time by using a name_prefix.
  # CloudWatch will append a random suffix to this prefix, which prevents
  # collisions when the same stack is applied more than once.  Do not
  # specify `name` at the same time as `name_prefix`.
  name_prefix       = "/ecs/${var.alb_name}-fargate-"
  retention_in_days = 14
}

## ECS Cluster
resource "aws_ecs_cluster" "this" {
  name = var.alb_name
  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}

## IAM role for ECS task execution (pull image, write logs, read secrets/parameters at startup)
resource "aws_iam_role" "ecs_task_execution" {
  # Use a name_prefix so that each apply creates a uniquely named role,
  # avoiding EntityAlreadyExists errors when the role was created during
  # a failed apply.  IAM will append a random suffix to this prefix.
  name_prefix = "${var.alb_name}-ecs-task-execution-"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "ecs-tasks.amazonaws.com" },
      Action    = "sts:AssumeRole"
    }]
  })
}

# Attach AWS managed policy for ECR pull/logs and Fargate
resource "aws_iam_role_policy_attachment" "ecs_exec_managed" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

## Additional execution policy to read parameters and secrets
resource "aws_iam_policy" "ecs_exec_ssm_secrets_read" {
  # Use a name_prefix so the policy name remains unique on each apply.
  name_prefix = "${var.alb_name}-ecs-exec-ssm-secrets-read-"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      {
        Sid      = "SSMParametersRead",
        Effect   = "Allow",
        Action   = ["ssm:GetParameter","ssm:GetParameters","ssm:GetParametersByPath"],
        Resource = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.me.account_id}:parameter/*"
      },
      {
        Sid      = "SecretsManagerRead",
        Effect   = "Allow",
        Action   = ["secretsmanager:GetSecretValue","secretsmanager:DescribeSecret"],
        Resource = "arn:aws:secretsmanager:${data.aws_region.current.name}:${data.aws_caller_identity.me.account_id}:secret:*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_exec_ssm_secrets_read_attach" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = aws_iam_policy.ecs_exec_ssm_secrets_read.arn
}

## IAM role for the application running in the task (runtime)
resource "aws_iam_role" "ecs_task" {
  # Use a name_prefix so repeated applies don't collide with an
  # existing role.  This also differentiates from legacy EC2 roles.
  name_prefix = "${var.alb_name}-ecs-task-"
  assume_role_policy = aws_iam_role.ecs_task_execution.assume_role_policy
}

## Application-specific permissions (event streaming, config fetch)
resource "aws_iam_policy" "ecs_task_app" {
  # Use a name_prefix to ensure the policy name is unique each time.
  name_prefix = "${var.alb_name}-ecs-task-app-"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      {
        Sid    = "PutEvents",
        Effect = "Allow",
        Action = ["events:PutEvents"],
        Resource = "arn:aws:events:${data.aws_region.current.name}:${data.aws_caller_identity.me.account_id}:event-bus/default"
      },
      {
        Sid    = "WriteToS3",
        Effect = "Allow",
        Action = ["s3:PutObject","s3:AbortMultipartUpload","s3:PutObjectTagging"],
        Resource = "arn:aws:s3:::mirth-events-${data.aws_caller_identity.me.account_id}-${data.aws_region.current.name}/*"
      },
      {
        Sid    = "KmsUse",
        Effect = "Allow",
        Action = ["kms:Encrypt","kms:Decrypt","kms:GenerateDataKey","kms:DescribeKey"],
        Resource = "*"
      },
      {
        Sid    = "ReadTenantConfig",
        Effect = "Allow",
        Action = [
          "ssm:GetParameter","ssm:GetParameters","ssm:GetParametersByPath",
          "secretsmanager:GetSecretValue","secretsmanager:DescribeSecret"
        ],
        Resource = [
          "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.me.account_id}:parameter/*",
          "arn:aws:secretsmanager:${data.aws_region.current.name}:${data.aws_caller_identity.me.account_id}:secret:*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_task_app_attach" {
  role       = aws_iam_role.ecs_task.name
  policy_arn = aws_iam_policy.ecs_task_app.arn
}

## Security group for ECS tasks
resource "aws_security_group" "ecs_tasks" {
  # Use a name_prefix so each apply creates a unique security group.  This
  # prevents InvalidGroup.Duplicate errors when the same SG name already
  # exists in the VPC from a previous failed apply.
  name_prefix = "${var.alb_name}-ecs-tasks-sg-"
  description = "Allow inbound from ALB on container port; all egress"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  # Tag the SG with a stable human‑readable name (without suffix) so it can
  # be identified in the console even though the actual SG name includes
  # a random suffix appended by AWS.
  tags = { Name = "${var.alb_name}-ecs-tasks-sg" }
}

## Allow traffic from the ALB security group to tasks on the container port
resource "aws_security_group_rule" "alb_to_tasks_ingress" {
  type                     = "ingress"
  description              = "Allow ALB to reach ECS tasks on container port"
  from_port                = var.container_port
  to_port                  = var.container_port
  protocol                 = "tcp"
  source_security_group_id = var.alb_sg_id
  security_group_id        = aws_security_group.ecs_tasks.id
}

## Random suffix to ensure ECS service name uniqueness
# This resource generates a stable random string on the first apply.  It is
# persisted in Terraform state so the suffix does not change on
# subsequent applies, preventing duplicate services while avoiding
# name collisions with existing services in the cluster.
resource "random_string" "ecs_service_suffix" {
  length  = 6
  upper   = true
  special = false
}

## ECS task definition for the API container
resource "aws_ecs_task_definition" "api" {
  family                   = "ehr-integration-api-v2"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = 512
  memory                   = 1024
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  container_definitions = jsonencode([
    {
      name      = "api",
      image     = var.ecr_image,
      essential = true,
      portMappings = [
        {
          containerPort = var.container_port,
          hostPort      = var.container_port,
          protocol      = "tcp"
        }
      ],
      environment = [
        { name = "PORT",       value = tostring(var.container_port) },
        { name = "AWS_REGION", value = var.region },
        { name = "LOG_LEVEL",  value = "INFO" }
      ],
      logConfiguration = {
        logDriver = "awslogs",
        options = {
          awslogs-group         = aws_cloudwatch_log_group.ecs.name,
          awslogs-region        = var.region,
          awslogs-stream-prefix = "api"
        }
      }
    }
  ])
}

## ECS service referencing the ALB target group
resource "aws_ecs_service" "api" {
  # Use a unique service name to avoid idempotency errors when the same
  # service name already exists in the cluster from a prior deployment.
  # Include the container port in the name so that a change in port
  # (e.g., from 8443 to 8000) results in a distinct service.  This
  # prevents "Creation of service was not idempotent" errors when a
  # previous service with the same name is still being deleted.
  name            = "${var.alb_name}-api-fargate-${var.container_port}-${random_string.ecs_service_suffix.result}"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.api.arn
  desired_count   = var.desired_count
  enable_execute_command = true

  launch_type = "FARGATE"

  network_configuration {
    subnets         = length(var.private_subnet_ids) > 0 ? var.private_subnet_ids : var.public_subnet_ids
    security_groups = [aws_security_group.ecs_tasks.id]
    assign_public_ip = var.assign_public_ip
  }

  load_balancer {
    # Associate the ECS service with the ALB target group provisioned in `alb.tf`.
    # The target group may rotate on each deployment via `random_integer.tg_app`,
    # so we reference it indirectly through the aws_lb_target_group resource.
    target_group_arn = aws_lb_target_group.app.arn
    container_name   = "api"
    container_port   = var.container_port
  }

  depends_on = [aws_lb_listener.https]
}