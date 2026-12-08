terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "eu-north-1"
  default_tags {
    tags = {
      Project = "labseis"
    }
  }
}

variable "my_ip" {
  description = "Sinu avalik IP-aadress kujul 1.2.3.4/32"
  type        = string
}

variable "ssh_public_key" {
  description = "Control'i avaliku SSH-võtme fail"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

resource "aws_security_group" "web" {
  name        = "k06-web"
  description = "K6 veebiserver"
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = var.my_ip
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = var.my_ip
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_egress_rule" "valja" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_key_pair" "control" {
  key_name   = "k06-control"
  public_key = file(pathexpand(var.ssh_public_key))
}

resource "aws_instance" "web" {
  ami                         = data.aws_ssm_parameter.ubuntu.value
  instance_type               = "t3.micro"
  key_name                    = aws_key_pair.control.key_name
  vpc_security_group_ids      = [aws_security_group.web.id]
  user_data_replace_on_change = true
  user_data                   = <<-EOT
    #!/bin/bash
    apt-get update
    apt-get install -y nginx
    echo "<h1>Tere pilvest!</h1><p>See server maksab umbes 2 senti tunnis. Ära unusta tofu destroy.</p>" > /var/www/html/index.html
  EOT

  tags = {
    Name = "k06-web"
  }
}

output "ip" {
  value = aws_instance.web.public_ip
}