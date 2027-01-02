
variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
}

variable "availability_zone" {
  description = "Availability zone for deployment"
  type        = string
}

variable "ami_id" {
  description = "Amazon Linux 2023 AMI ID"
  type        = string
}

variable "vpc_cidr_block" {
  description = "CIDR block for the VPC"
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr_block, 0))
    error_message = "The VPC CIDR block must be a valid IPv4 CIDR."
  }
}
variable "subnet_cidr_block" {
  description = "CIDR block for the public subnet"
  type        = string

  validation {
    condition = (
      can(cidrhost(var.subnet_cidr_block, 0)) &&
      can(cidrhost(var.subnet_cidr_block, -1))
    )
    error_message = "The subnet CIDR block must be a valid IPv4 CIDR."
  }

  validation {
    condition = (
      tonumber(split("/", var.subnet_cidr_block)[1]) >=
      tonumber(split("/", var.vpc_cidr_block)[1]) &&
      can(cidrhost(var.vpc_cidr_block, 0)) &&
      sum([
        for i, octet in split(".", cidrhost(var.subnet_cidr_block, 0)) :
        tonumber(octet) * pow(256, 3 - i)
        ]) >= sum([
        for i, octet in split(".", cidrhost(var.vpc_cidr_block, 0)) :
        tonumber(octet) * pow(256, 3 - i)
      ]) &&
      sum([
        for i, octet in split(".", cidrhost(var.subnet_cidr_block, -1)) :
        tonumber(octet) * pow(256, 3 - i)
        ]) <= sum([
        for i, octet in split(".", cidrhost(var.vpc_cidr_block, -1)) :
        tonumber(octet) * pow(256, 3 - i)
      ])
    )
    error_message = "The subnet must be completely inside the VPC CIDR block."
  }
}

variable "env_prefix" {
  description = "Unique environment prefix for resource names"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "public_key" {
  description = "Path to the SSH public key"
  type        = string
}

variable "backend_servers" {
  description = "Backend server configuration"

  type = list(object({
    name        = string
    suffix      = string
    script_path = string
  }))
}
