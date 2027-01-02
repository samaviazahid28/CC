
output "vpc_id" {
  description = "ID of the created VPC"
  value       = aws_vpc.myapp_vpc.id
}

output "subnet_id" {
  description = "ID of the public subnet"
  value       = module.networking.subnet_id
}

output "igw_id" {
  description = "ID of the Internet Gateway"
  value       = module.networking.igw_id
}

output "route_table_id" {
  description = "ID of the public route table"
  value       = module.networking.route_table_id
}

output "nginx_public_ip" {
  description = "Public IP of Nginx server"
  value       = module.nginx_server.public_ip
}

output "nginx_instance_id" {
  description = "Nginx EC2 instance ID"
  value       = module.nginx_server.instance_id
}

output "backend_servers_info" {
  description = "Backend server information"

  value = {
    for name, server in module.backend_servers : name => {
      instance_id = server.instance_id
      private_ip  = server.private_ip
      public_ip   = server.public_ip
    }
  }
}

output "configuration_guide" {
  description = "Deployment configuration guide"

  value = <<-EOT
    Nginx HTTPS URL: https://${module.nginx_server.public_ip}

    Backend servers:
    web-1: ${module.backend_servers["web-1"].private_ip}
    web-2: ${module.backend_servers["web-2"].private_ip}
    web-3: ${module.backend_servers["web-3"].private_ip}
  EOT
}
