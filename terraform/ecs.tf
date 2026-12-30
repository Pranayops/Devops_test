resource "aws_ecs_cluster" "app" {
  name = "orders"
}

resource "aws_iam_role_policy_attachment" "ecs" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEC2ContainerServiceforEC2Role"
}

resource "aws_ecs_task_definition" "app" {
  family       = "orders"
  network_mode = "bridge"
  container_definitions = jsonencode([{
    name         = "orders"
    image        = "${data.aws_ecr_repository.app.repository_url}:${var.image_tag}"
    memory       = 256
    portMappings = [{ containerPort = 5000, hostPort = 5000 }]
    healthCheck  = { command = ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')"] }
    logConfiguration = {
      logDriver = "awslogs"
      options   = { "awslogs-group" = aws_cloudwatch_log_group.app.name, "awslogs-region" = var.region }
    }
  }])
}

resource "aws_ecs_service" "app" {
  name                               = "orders"
  cluster                            = aws_ecs_cluster.app.id
  task_definition                    = aws_ecs_task_definition.app.arn
  desired_count                      = 1
  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100
  depends_on                         = [aws_instance.app]

  lifecycle { ignore_changes = [task_definition] }
}