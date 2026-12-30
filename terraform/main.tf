terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

variable "region" { default = "us-east-1" }
variable "instance_type" { default = "t3.micro" }
variable "image_tag" { type = string }

data "aws_vpc" "default" { default = true }

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
  filter {
    name   = "availability-zone"
    values = ["${var.region}a"]
  }
}

data "aws_ssm_parameter" "ecs_ami" {
  name = "/aws/service/ecs/optimized-ami/amazon-linux-2023/recommended/image_id"
}

data "aws_ecr_repository" "app" { name = "orders-service" }

resource "aws_cloudwatch_log_group" "app" {
  name              = "/orders-service"
  retention_in_days = 7
}

resource "aws_security_group" "app" {
  name        = "orders-service-sg"
  description = "Orders service"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "App port"
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "app" {
  ami                         = data.aws_ssm_parameter.ecs_ami.value
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnets.default.ids[0]
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.app.name
  user_data_replace_on_change = true
  user_data                   = "#!/bin/bash\necho ECS_CLUSTER=${aws_ecs_cluster.app.name} >> /etc/ecs/ecs.config\n"

  metadata_options { http_tokens = "required" }
  credit_specification { cpu_credits = "standard" }

  depends_on = [aws_iam_role_policy.app, aws_iam_role_policy_attachment.ecs]

  tags = {
    Name = "orders-service"
  }
}

output "public_url" {
  value = "http://${aws_instance.app.public_ip}:5000"
}
