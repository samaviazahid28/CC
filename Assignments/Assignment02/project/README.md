# Assignment 02: Multi-Tier Web Stack with Terraform and Nginx

## 1. Project Overview

This project deploys a multi-tier web application on AWS using Terraform. It uses an Nginx frontend server to receive HTTP/HTTPS requests and distribute traffic to three Apache backend servers.

The infrastructure is provisioned using reusable Terraform modules. The frontend provides HTTPS, load balancing, caching, backup failover, custom error pages, rate limiting, and security headers.

## 2. Architecture Diagram

```text
                     Internet Users
                           |
                           |
                    HTTP (80) / HTTPS (443)
                           |
                           v
                 +---------------------+
                 |   Nginx Frontend    |
                 |   Public EC2        |
                 |                     |
                 | HTTPS / SSL         |
                 | Load Balancing      |
                 | Proxy Caching       |
                 | Rate Limiting       |
                 +---------------------+
                           |
              HTTP traffic on port 80
                           |
              +------------+------------+
              |            |            |
              v            v            v
        +-----------+ +-----------+ +-----------+
        |  web-1    | |  web-2    | |  web-3    |
        |  Apache   | |  Apache   | |  Apache   |
        |  Primary  | |  Primary  | |  Backup   |
        +-----------+ +-----------+ +-----------+
              |
              |
       All servers are deployed
       inside one public subnet
              |
              v
        +----------------+
        |    AWS VPC     |
        |   10.0.0.0/16  |
        +----------------+
              |
              v
       Internet Gateway
```

**Architecture notes:**
- One AWS VPC contains one public subnet.
- One Nginx EC2 instance acts as the frontend.
- Three Apache EC2 instances act as backend servers.
- web-1 and web-2 are primary servers.
- web-3 is configured as a backup server.
- All four instances are deployed in one availability zone.

## 3. Technologies Used

- AWS EC2
- AWS VPC, Subnet, Internet Gateway and Route Table
- Terraform
- Nginx
- Apache HTTP Server
- Linux / Amazon Linux 2023
- Bash scripting
- OpenSSL
- Git and GitHub

## 4. Project Structure

```text
project/
├── main.tf
├── variables.tf
├── locals.tf
├── outputs.tf
├── terraform.tfvars.example
├── README.md
├── .gitignore
├── modules/
│   ├── networking/
│   ├── security/
│   └── webserver/
└── scripts/
    ├── nginx-setup.sh
    ├── apache-setup.sh
    └── health-check.sh
```

## 5. Prerequisites

Before deploying the project, install or configure:

1. An AWS account with permission to create EC2 and networking resources.
2. Terraform CLI.
3. AWS CLI.
4. Git.
5. An SSH key pair.
6. An AWS access key configured locally or in Codespaces.

The project uses the AWS region `ap-southeast-1` (Asia Pacific – Singapore).

## 6. Deployment Instructions

### Step 1: Clone the Repository

```bash
git clone https://github.com/samaviazahid28/CC.git
cd CC/Assignments/Assignment02/project
```

### Step 2: Generate an SSH Key

```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519
```

### Step 3: Configure AWS Credentials

```bash
aws configure
```

Provide the AWS access key, secret access key, region, and output format when prompted.

Never commit AWS credentials or private SSH keys to GitHub.

### Step 4: Configure Terraform Variables

Create `terraform.tfvars` using `terraform.tfvars.example` as a reference.

Set the required values:
- AWS region
- Availability zone
- Amazon Linux 2023 AMI ID
- VPC CIDR block
- Public subnet CIDR block
- Environment prefix
- EC2 instance type
- SSH public key path
- Backend server definitions

### Step 5: Initialize Terraform

```bash
terraform init
```

### Step 6: Validate Configuration

```bash
terraform validate
```

### Step 7: Review Deployment Plan

```bash
terraform plan
```

### Step 8: Deploy Infrastructure

```bash
terraform apply
```

Review the proposed changes and confirm the deployment when prompted.

### Step 9: View Outputs

```bash
terraform output
```

The outputs provide the VPC ID, subnet ID, Internet Gateway ID, route table ID, Nginx public IP, and backend server information.

## 7. Terraform Modules

### Networking Module

The networking module creates:
- Internet Gateway
- Public subnet
- Default route table configuration
- Route table association

The VPC is created in the root `main.tf` file. Its ID and default route table ID are passed to the networking module.

The public subnet uses the route `0.0.0.0/0` through the Internet Gateway.

### Security Module

The security module creates two security groups:
- Nginx frontend security group
- Apache backend security group

### Webserver Module

The reusable webserver module provisions EC2 instances.

It is used once for the Nginx frontend and multiple times for the Apache backend servers.

## 8. Module Inputs and Outputs

| Module | Important Inputs | Outputs |
|---|---|---|
| Networking | VPC ID, default route table ID, subnet CIDR, availability zone, environment prefix | Subnet ID, Internet Gateway ID, route table ID |
| Security | VPC ID, environment prefix, current public IP | Nginx security group ID, backend security group ID |
| Webserver | Instance name, AMI ID, instance type, subnet ID, security group ID, SSH public key, setup script | Instance ID, public IP, private IP |

Root Terraform outputs include:
- `vpc_id`
- `subnet_id`
- `igw_id`
- `route_table_id`
- `nginx_public_ip`
- `nginx_instance_id`
- `backend_servers_info`
- `configuration_guide`

## 9. Security Group Rules

| Security Group | Port | Protocol | Source |
|---|---:|---|---|
| Nginx | 22 | TCP | Current Codespaces public IP |
| Nginx | 80 | TCP | 0.0.0.0/0 |
| Nginx | 443 | TCP | 0.0.0.0/0 |
| Backend | 22 | TCP | Current Codespaces public IP |
| Backend | 80 | TCP | Nginx security group |

All outbound traffic is allowed.

Backend HTTP access is restricted to the Nginx security group instead of being publicly accessible.

## 10. Backend Configuration

Three Apache backend servers are configured:

| Server | Role | Private IP |
|---|---|---|
| web-1 | Primary | 10.0.10.62 |
| web-2 | Primary | 10.0.10.135 |
| web-3 | Backup | 10.0.10.136 |

Nginx distributes requests between web-1 and web-2. web-3 is configured as a backup server and can serve requests when both primary backends are unavailable.

The Apache setup script installs HTTPD, configures the hostname, retrieves instance metadata using IMDSv2, creates a server information webpage, and starts the service.

## 11. Nginx Configuration

The Nginx frontend provides the following features:

### HTTPS and HTTP Redirect

- HTTP traffic on port 80 redirects to HTTPS.
- HTTPS uses a self-signed SSL certificate generated using OpenSSL.
- The certificate includes the frontend public IP as its Subject Alternative Name.

### Load Balancing and Failover

- web-1 and web-2 are primary upstream servers.
- web-3 is the backup upstream server.
- Nginx forwards requests to available backend servers.

### Proxy Caching

Nginx uses a local proxy cache directory:

`/var/cache/nginx`

Successful HTTP 200 responses are cached for 10 minutes.

### Request Rate Limiting

The `/backend-check` endpoint uses:

- Rate: 2 requests per second.
- Burst: 3 requests.
- Rejection status: HTTP 429.

### Security Headers

The following headers are configured:

- `X-Frame-Options: SAMEORIGIN`
- `X-Content-Type-Options: nosniff`
- `Referrer-Policy: strict-origin-when-cross-origin`

### Custom Error Pages

Custom pages are configured for:

- HTTP 404 — Page Not Found
- HTTP 502 — Bad Gateway
- HTTP 503 — Service Unavailable

`proxy_intercept_errors on` allows Nginx to display custom pages for intercepted proxied errors.

## 12. Health Monitoring

The project includes `scripts/health-check.sh`.

The script:
1. Checks all three backend servers using their private IP addresses.
2. Sends HTTP requests using curl.
3. Runs checks every 30 seconds.
4. Records healthy and unhealthy status.
5. Generates an ALERT entry when a backend is unavailable.

The health log is stored on the Nginx server at:

`/var/log/backend-health.log`

The health-check script was tested by stopping Apache on web-3, verifying the unhealthy alert, restarting Apache, and confirming that the log reported the backend as healthy again.

## 13. Testing and Verification

The project was tested using the following scenarios:

1. Terraform initialization and validation.
2. Terraform deployment and output verification.
3. Nginx HTTPS access.
4. HTTP-to-HTTPS redirection.
5. Backend load balancing between web-1 and web-2.
6. Proxy cache miss and cache hit.
7. Primary backend failure and backup activation.
8. Restoration of primary backend services.
9. SSL certificate verification.
10. HTTPS security headers verification.
11. Custom 404 and 502 error pages.
12. Rate limiting and HTTP 429 responses.
13. Backend health monitoring and recovery detection.

## 14. Log Locations

| Log | Location |
|---|---|
| Nginx access log | `/var/log/nginx/access.log` |
| Nginx error log | `/var/log/nginx/error.log` |
| Backend health log | `/var/log/backend-health.log` |
| Health monitor console output | `/tmp/health-check-console.log` |

## 15. Troubleshooting

### Nginx is not running

Check the service:

```bash
sudo systemctl status nginx
```

Validate configuration:

```bash
sudo nginx -t
```

Restart Nginx if necessary:

```bash
sudo systemctl restart nginx
```

### Apache backend is unavailable

Check Apache:

```bash
sudo systemctl status httpd
```

Start Apache:

```bash
sudo systemctl start httpd
```

### Backend connection failure

Check the Nginx error log:

```bash
sudo tail -50 /var/log/nginx/error.log
```

Verify the backend private IPs and security-group access.

### Terraform errors

Run:

```bash
terraform validate
terraform plan
```

Check AWS credentials and required variables.

## 16. Architecture Limitations

- All EC2 instances are deployed in one public subnet and one availability zone.
- The frontend uses a single Nginx instance, so it is a single point of failure.
- The SSL certificate is self-signed and is intended for lab demonstration rather than public production use.
- The backend health-check script reports server status but does not automatically restart Apache.
- A production deployment should consider multiple availability zones, a highly available frontend, private backend subnets, and managed TLS certificates.

## 17. Cleanup

After completing all assignment tests and documentation, remove AWS resources created by Terraform:

```bash
terraform destroy
```

Review the proposed resource deletions and confirm only when ready.

Verify that Terraform state is empty:

```bash
terraform state list
```

Also verify that the project's AWS resources have been removed from the selected AWS region.

**Important:** Do not run `terraform destroy` until all required screenshots and submission files have been saved.

## 18. Author

- **Student:** Samavia Zahid
- **Course:** Cloud Computing
- **Assignment:** Assignment 02
- **GitHub:** [samaviazahid28](https://github.com/samaviazahid28)
- **Repository:** [CC](https://github.com/samaviazahid28/CC)

