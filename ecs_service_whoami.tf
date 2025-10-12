resource "aws_ecs_task_definition" "whoami" {
  family = "${local.name}-whoami"

  container_definitions = jsonencode([
    {
      name              = "whoami"
      image             = "traefik/whoami"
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
          "awslogs-group"         = aws_cloudwatch_log_group.whoami.name
          "awslogs-region"        = data.aws_region.current.id
          "awslogs-stream-prefix" = "whoami"
        }
      }
    }
  ])

  requires_compatibilities = ["MANAGED_INSTANCES"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
}

resource "aws_cloudwatch_log_group" "whoami" {
  name              = "/ecs/${local.name}/whoami"
  retention_in_days = 7
}

resource "aws_ecs_service" "whoami" {
  name            = "whoami"
  cluster         = aws_ecs_cluster.default.id
  task_definition = aws_ecs_task_definition.whoami.arn
  desired_count   = 1

  capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.example.name
    weight            = 1
    base              = 0
  }

  network_configuration {
    subnets         = [aws_subnet.public_1.id]
    security_groups = [aws_security_group.ecs_host.id]
  }
}
