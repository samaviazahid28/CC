
variable "vpc_id" {
  description = "ID of the root VPC"
  type        = string
}

variable "default_route_table_id" {
  description = "Default route table ID of the VPC"
  type        = string
}

variable "subnet_cidr_block" {
  description = "CIDR block for the public subnet"
  type        = string
}

variable "availability_zone" {
  description = "Availability zone for the subnet"
  type        = string
}

variable "env_prefix" {
  description = "Environment prefix for resource names"
  type        = string
}
