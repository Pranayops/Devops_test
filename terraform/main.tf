terraform {
  required_version = ">= 1.5.0"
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

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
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
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnets.default.ids[0]
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.app.name
  user_data_replace_on_change = true

  metadata_options { http_tokens = "required" }
  credit_specification { cpu_credits = "standard" }

  user_data = replace(templatefile("${path.module}/user_data.sh", {
    region    = var.region
    registry  = split("/", data.aws_ecr_repository.app.repository_url)[0]
    image     = "${data.aws_ecr_repository.app.repository_url}:${var.image_tag}"
    log_group = aws_cloudwatch_log_group.app.name
  }), "\r", "")

  depends_on = [aws_iam_role_policy.app]

  tags = {
    Name = "orders-service"
  }
}

output "public_url" {
  value = "http://${aws_instance.app.public_ip}:5000"
}