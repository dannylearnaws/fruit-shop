terraform {
  required_version = ">= 1.10"
  required_providers {
    aws    = { source = "hashicorp/aws", version = "~> 6.0" }
    random = { source = "hashicorp/random", version = "~> 3.0" }
  }
}

provider "aws" {
  region = "eu-north-1"
  default_tags {
    tags = { project = "fruit-shop" }
  }
}

data "aws_caller_identity" "me" {}

locals {
  # Our ten clusters. This list is the heart of everything.
  all = {
    control = { kind = "servers", servers = 2 }
    shop-1  = { kind = "servers", servers = 1 }
    shop-2  = { kind = "servers", servers = 1 }
    shop-3  = { kind = "servers", servers = 1 }
    shop-4  = { kind = "servers", servers = 1 }
    shop-5  = { kind = "servers", servers = 1 }
    shop-6  = { kind = "servers", servers = 1 }
    shop-7  = { kind = "fargate", servers = 0 }
    shop-8  = { kind = "fargate", servers = 0 }
    shop-9  = { kind = "fargate", servers = 0 }
  }

  clusters = { for name, c in local.all : name => c if length(var.only) == 0 || contains(var.only, name) }
  servers  = { for name, c in local.clusters : name => c if c.kind == "servers" }
  fargate  = { for name, c in local.clusters : name => c if c.kind == "fargate" }
  shops    = { for name, c in local.clusters : name => c if name != "control" }
}

variable "only" {
  description = "Build only these clusters. Empty means all ten."
  type        = list(string)
  default     = []
}

variable "server_type" {
  default = "m7i-flex.large" # 2 processors, 8 GB. Allowed in the free plan.
}
