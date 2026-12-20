resource "aws_ecs_task_definition" "whoami_arm64" {
  family = "${local.name}-whoami-arm64"

  container_definitions = jsonencode([
    {
      name              = "whoami"
      image             = "traefik/whoami:v1.11.0-arm64"
      essential         = true
      memory            = 512
      memoryReservation = 256

      portMappings = [
        {
          containerPort = 80
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.whoami_arm64.name
          "awslogs-region"        = data.aws_region.current.region
          "awslogs-stream-prefix" = "whoami-arm64"
        }
      }
    }
  ])

  requires_compatibilities = ["MANAGED_INSTANCES"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn

  runtime_platform {
    cpu_architecture        = "ARM64"
    operating_system_family = "LINUX"
  }
}

resource "aws_cloudwatch_log_group" "whoami_arm64" {
  name              = "/ecs/${local.name}/whoami-arm64"
  retention_in_days = 7
}

resource "aws_ecs_service" "whoami_arm64" {
  name            = "whoami-arm64"
  cluster         = aws_ecs_cluster.default.id
  task_definition = aws_ecs_task_definition.whoami_arm64.arn
  desired_count   = 1

  capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.example.name
    weight            = 1
    base              = 0
  }

  network_configuration {
    subnets         = [aws_subnet.public_1.id]
    security_groups = [aws_security_group.ecs_service_whoami.id]
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.whoami.arn
    container_name   = "whoami"
    container_port   = 80
  }
}
