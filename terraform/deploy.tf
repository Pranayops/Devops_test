resource "aws_iam_user" "deploy" {
  name          = "orders-ci-deploy"
  force_destroy = true
}

resource "aws_iam_user_policy" "deploy" {
  name = "ecs-deploy"
  user = aws_iam_user.deploy.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = "ecs:RegisterTaskDefinition", Resource = "*" },
      { Effect = "Allow", Action = ["ecs:UpdateService", "ecs:DescribeServices"], Resource = aws_ecs_service.app.id }
    ]
  })
}
