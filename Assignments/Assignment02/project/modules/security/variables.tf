
variable "vpc_id" {
  description = "VPC ID for security groups"
  type        = string
}

variable "env_prefix" {
  description = "Environment prefix"
  type        = string
}

variable "my_ip" {
  description = "Public IP address of the Codespace"
  type        = string
}
