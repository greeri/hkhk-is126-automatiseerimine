terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  region = "eu-north-1"
  default_tags {
    tags = {
      Project   = "labseis"
      Owner     = var.omanik
      ManagedBy = "terragrunt"
    }
  }
}

variable "my_ip" {
  description = "Sinu avalik IP-aadress kujul 1.2.3.4/32"
  type        = string
}

variable "omanik" {
  description = "Sinu GitHubi kasutajanimi"
  type        = string
}

variable "toosolmed" {
  description = "Töösõlmede nimed"
  type        = set(string)
  default     = ["too1", "too2", "too3"]
}

variable "image_owner" {
  description = "Kelle ghcr.io-s on Labori seisu image'id"
  type        = string
}

variable "image_tag" {
  description = "Image'i silt"
  type        = string
}

resource "random_password" "k3s" {
  length  = 32
  special = false
}

data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

data "aws_vpc" "vaikimisi" {
  default = true
}

data "aws_subnets" "vaikimisi" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.vaikimisi.id]
  }
}

resource "aws_iam_role" "masin" {
  name = "k06-masin"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.masin.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "masin" {
  name = "k06-masin"
  role = aws_iam_role.masin.name
}

resource "aws_security_group" "lb" {
  name        = "k06-lb"
  description = "K6 koormusjaotur"
}

resource "aws_vpc_security_group_ingress_rule" "lb_http" {
  security_group_id = aws_security_group.lb.id
  cidr_ipv4         = var.my_ip
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "lb_staging" {
  security_group_id = aws_security_group.lb.id
  cidr_ipv4         = var.my_ip
  ip_protocol       = "tcp"
  from_port         = 81
  to_port           = 81
}

resource "aws_vpc_security_group_egress_rule" "lb_valja" {
  security_group_id = aws_security_group.lb.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "klaster" {
  name        = "k06-klaster"
  description = "K6 k3s klaster"
}

resource "aws_vpc_security_group_ingress_rule" "sisemine" {
  security_group_id            = aws_security_group.klaster.id
  referenced_security_group_id = aws_security_group.klaster.id
  ip_protocol                  = "-1"
}

resource "aws_vpc_security_group_ingress_rule" "nodeport" {
  security_group_id            = aws_security_group.klaster.id
  referenced_security_group_id = aws_security_group.lb.id
  ip_protocol                  = "tcp"
  from_port                    = 30080
  to_port                      = 30081
}

resource "aws_vpc_security_group_egress_rule" "klaster_valja" {
  security_group_id = aws_security_group.klaster.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_instance" "server" {
  ami                         = data.aws_ssm_parameter.ubuntu.value
  instance_type               = "t3.small"
  iam_instance_profile        = aws_iam_instance_profile.masin.name
  vpc_security_group_ids      = [aws_security_group.klaster.id]
  user_data_replace_on_change = true
  user_data = templatefile("${path.module}/server.sh", {
    token      = random_password.k3s.result
    production = templatefile("${path.module}/labseis.yaml.tftpl", { ns = "production", replicas = 2, nodeport = 30080, owner = var.image_owner, tag = var.image_tag })
    staging    = templatefile("${path.module}/labseis.yaml.tftpl", { ns = "staging", replicas = 1, nodeport = 30081, owner = var.image_owner, tag = var.image_tag })
    headlamp   = file("${path.module}/headlamp.yaml")
  })

  root_block_device {
    encrypted = true
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "k06-server"
  }
}

resource "aws_instance" "too" {
  for_each                    = var.toosolmed
  ami                         = data.aws_ssm_parameter.ubuntu.value
  instance_type               = "t3.small"
  iam_instance_profile        = aws_iam_instance_profile.masin.name
  vpc_security_group_ids      = [aws_security_group.klaster.id]
  user_data_replace_on_change = true
  user_data = templatefile("${path.module}/too.sh", {
    token  = random_password.k3s.result
    server = aws_instance.server.private_ip
  })

  root_block_device {
    encrypted = true
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "k06-${each.key}"
  }
}

resource "aws_lb" "tere" {
  name               = "k06-tere"
  load_balancer_type = "application"
  security_groups    = [aws_security_group.lb.id]
  subnets            = data.aws_subnets.vaikimisi.ids
}

locals {
  masinad = merge({ server = aws_instance.server.id }, { for k, m in aws_instance.too : k => m.id })
}

resource "aws_lb_target_group" "production" {
  name     = "k06-production"
  port     = 30080
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.vaikimisi.id
  health_check {
    path     = "/health"
    interval = 10
  }
}

resource "aws_lb_target_group_attachment" "production" {
  for_each         = local.masinad
  target_group_arn = aws_lb_target_group.production.arn
  target_id        = each.value
  port             = 30080
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.tere.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.production.arn
  }
}

resource "aws_lb_target_group" "staging" {
  name     = "k06-staging"
  port     = 30081
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.vaikimisi.id
  health_check {
    path     = "/health"
    interval = 10
  }
}

resource "aws_lb_target_group_attachment" "staging" {
  for_each         = local.masinad
  target_group_arn = aws_lb_target_group.staging.arn
  target_id        = each.value
  port             = 30081
}

resource "aws_lb_listener" "staging" {
  load_balancer_arn = aws_lb.tere.arn
  port              = 81
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.staging.arn
  }
}

output "url" {
  value = "http://${aws_lb.tere.dns_name}"
}

output "staging" {
  value = "http://${aws_lb.tere.dns_name}:81"
}

output "server_id" {
  value = aws_instance.server.id
}