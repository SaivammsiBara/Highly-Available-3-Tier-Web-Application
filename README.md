# Baraluxe — Highly Available 3-Tier AWS Web Application

**Infrastructure as Code · AWS · Terraform · Linux · Networking · EC2 · Auto Scaling · ALB · RDS · Node.js**

Baraluxe is a cloud-hosted e-commerce demonstration application deployed on a three-tier AWS architecture. Terraform provisions the infrastructure across two Availability Zones in Singapore (`ap-southeast-1`).

The project demonstrates network segmentation, private application and database tiers, load balancing, EC2 Auto Scaling, managed MySQL, IAM-based secret retrieval, automated instance bootstrap, database migrations, and failure-recovery testing.

> **Project status:** The storefront and Products API were tested successfully. Demo order `BLX-1` was independently verified in Amazon RDS with four associated order items. An EC2 termination test demonstrated automatic replacement by the Auto Scaling Group.

---

## Table of Contents

- [Project Overview](#project-overview)
- [Architecture](#architecture)
- [AWS Services](#aws-services)
- [Network Design](#network-design)
- [Application and Compute Tier](#application-and-compute-tier)
- [Database Design](#database-design)
- [Security Controls](#security-controls)
- [Terraform Architecture](#terraform-architecture)
- [Repository Structure](#repository-structure)
- [Deployment Guide](#deployment-guide)
- [Application Verification](#application-verification)
- [Resilience Testing](#resilience-testing)
- [Screenshots and Evidence](#screenshots-and-evidence)
- [Cost Management and Cleanup](#cost-management-and-cleanup)
- [Known Limitations and Future Improvements](#known-limitations-and-future-improvements)

---

## Project Overview

The architecture separates the application into three logical tiers:

1. **Presentation Tier:** An internet-facing Application Load Balancer (ALB) receives HTTP requests and forwards them to application instances.
2. **Application Tier:** Amazon EC2 instances run the Node.js/Express application in private subnets. An Auto Scaling Group maintains desired capacity across two Availability Zones.
3. **Database Tier:** Amazon RDS for MySQL runs in private database subnets with Multi-AZ deployment.

EC2 instances retrieve the database password from AWS Systems Manager Parameter Store using an attached IAM instance role. Versioned SQL migrations initialize the database schema.

### Project Facts

| Item | Deployed Configuration |
|---|---|
| Cloud Provider | AWS |
| Region | `ap-southeast-1` (Singapore) |
| VPC CIDR | `10.6.0.0/16` |
| Availability Zones | `ap-southeast-1a`, `ap-southeast-1b` |
| Subnets | 2 public, 2 private application, 2 private database |
| Application | Node.js 20 / Express |
| Compute | EC2 `t3.micro` |
| Load Balancer | Internet-facing Application Load Balancer |
| Application Port | `3001` |
| Database | Amazon RDS for MySQL, `db.t3.micro`, Multi-AZ |
| Infrastructure as Code | Terraform |

---

## Architecture

![Baraluxe — Highly Available 3-Tier AWS Architecture](docs/architecture.png)

This is a logical architecture view. RDS Multi-AZ replication and failover are managed by AWS; the standby is not an application read target.

### Architecture Flow

```text
                         Internet
                            |
                    Internet Gateway
                            |
                Application Load Balancer
                     Public Subnets
                      /          \
                     /            \
              Availability Zone A  Availability Zone B
                     |              |
                App EC2 Instance  App EC2 Instance
                 Private Subnet    Private Subnet
                     |              |
                     +------+-------+
                            |
                       RDS MySQL
                     Private Subnets
                         Multi-AZ

             Auto Scaling Group manages
             EC2 instance capacity and replacement
```

The Auto Scaling Group manages the application EC2 instances. The application instances connect directly to the RDS database through the private network.

---

## AWS Services

| Service | Role |
|---|---|
| Amazon VPC | Isolated network for the application |
| Public and Private Subnets | Separate internet-facing, application and database resources |
| Internet Gateway | Internet connectivity for public resources |
| NAT Gateways | Outbound internet access from private application subnets |
| Application Load Balancer | Distributes HTTP traffic to application instances |
| Amazon EC2 | Runs the Node.js application |
| EC2 Auto Scaling | Maintains application capacity and replaces instances |
| EC2 Launch Template | Defines instance configuration and bootstrap |
| Amazon RDS for MySQL | Managed relational database |
| Systems Manager Parameter Store | Stores the database password as an encrypted SecureString |
| AWS IAM | Grants EC2 permission to retrieve the database secret and use Systems Manager |
| Amazon CloudWatch | Provides metrics used by Auto Scaling target tracking |
| Terraform | Provisions and manages AWS infrastructure |
| GitHub Actions | Automates Terraform formatting and validation checks |
| GitHub | Hosts infrastructure and application source code |

---

## Network Design

- Region: `ap-southeast-1`
- VPC CIDR: `10.6.0.0/16`
- Availability Zones: 2
- Public Subnets: 2
- Private Application Subnets: 2
- Private Database Subnets: 2
- NAT Gateways: 2

### Subnet Allocation

| Tier | Availability Zone | CIDR | Purpose |
|---|---|---|---|
| Public | `ap-southeast-1a` | `10.6.0.0/24` | ALB and NAT Gateway |
| Public | `ap-southeast-1b` | `10.6.1.0/24` | ALB and NAT Gateway |
| Private Application | `ap-southeast-1a` | `10.6.2.0/24` | Application EC2 |
| Private Application | `ap-southeast-1b` | `10.6.3.0/24` | Application EC2 |
| Private Database | `ap-southeast-1a` | `10.6.4.0/24` | RDS subnet group |
| Private Database | `ap-southeast-1b` | `10.6.5.0/24` | RDS subnet group |

The ALB is internet-facing and uses public subnets. Application instances run in private application subnets. RDS is deployed in private database subnets with public access disabled.

### Traffic Flow

- Internet traffic reaches the ALB through the Internet Gateway.
- The ALB forwards requests to application instances in private subnets.
- Application instances use NAT Gateways for outbound internet access when required.
- Database instances remain isolated in private database subnets.
- Database access is restricted to the application security group.

---

## Application and Compute Tier

The application is a Node.js 20 / Express service listening on port `3001`.

| Setting | Configuration |
|---|---|
| Operating System | Amazon Linux 2023 |
| EC2 Instance Type | `t3.micro` |
| Runtime | Node.js 20 |
| Application Port | `3001` |
| Auto Scaling Minimum / Desired / Maximum | 2 / 2 / 4 |
| Health Check Type | ELB |
| CPU Target Tracking | 60% |
| ALB Listener | HTTP :80 |
| Target Group Port | `3001` |

The Launch Template uses EC2 user data to automate instance initialization.

The bootstrap process:

1. Installs the required runtime and dependencies.
2. Retrieves application source code from its configured Git repository.
3. Configures the application environment.
4. Retrieves the database password from Systems Manager Parameter Store.
5. Installs Node.js dependencies.
6. Executes database migrations.
7. Configures the application as a systemd service.
8. Starts the application.

The Auto Scaling Group spans both private application subnets.

---

## Database Design

Amazon RDS for MySQL provides persistent application data storage.

| Setting | Configuration |
|---|---|
| Engine | MySQL |
| Instance Class | `db.t3.micro` |
| Allocated Storage | 20 GB gp3 |
| Deployment | Multi-AZ |
| Public Access | Disabled |
| Storage Encryption | Enabled |
| Backup Retention | 1 day |
| Database Name | `BaraluxeDb` |

The application schema includes `CUSTOMERS`, `Products`, `Orders` and `OrderItems`.

SQL migration scripts create the schema and initialize the required application data. The migration runner tracks applied migrations and uses a MySQL advisory lock to avoid concurrent migrations.

### Database Credential Flow

1. Terraform generates the database password.
2. The password is stored in Systems Manager Parameter Store as a SecureString.
3. The EC2 instance role is allowed to retrieve the specific parameter.
4. Application bootstrap retrieves the password and writes the protected application environment file.
5. The Node.js application uses the environment configuration to connect to RDS.

The database password is not stored in the Git repository.

---

## Security Controls

- Application EC2 instances run in private subnets.
- RDS is private and has public access disabled.
- The ALB accepts inbound HTTP traffic on port `80`.
- Application traffic on port `3001` is restricted to the ALB security group.
- Database traffic on port `3306` is restricted to the application security group.
- EC2 uses an IAM instance role instead of embedded AWS access keys.
- Permission to retrieve the database password is scoped to the relevant SSM parameter.
- The database password is stored as an encrypted SecureString.
- RDS storage encryption is enabled.
- The EC2 Launch Template requires IMDSv2.

**Security note:** The demonstration currently uses HTTP rather than HTTPS. This is not a production-ready configuration without TLS, a domain, application hardening and operational controls.

---

## Terraform Architecture

The infrastructure is organized into reusable Terraform modules to separate responsibilities and improve maintainability.

### Module Responsibilities

| Module | Responsibility |
|---|---|
| `network` | VPC, subnets, Internet Gateway, NAT Gateways, route tables and routing |
| `security` | Security groups and traffic access rules |
| `database` | RDS MySQL, subnet group and database configuration |
| `compute` | Application Load Balancer, target group, Launch Template and Auto Scaling Group |

IAM configuration is maintained at the environment level.

### Module Dependency Flow

```text
               environments/dev
                     |
                     |
               Network Module
                     |
               VPC and Subnets
                     |
           +----------+----------+
           |                     |
           v                     v
     Security Module       Database Module
           |                     |
      Security Groups        RDS MySQL
           |                     |
           +----------+----------+
                     |
                     v
                Compute Module
                     |
           +----------+----------+
           |                     |
           v                     v
        Application ALB       Auto Scaling
                                  |
                              EC2 Instances
```

The development environment connects the modules by passing VPC IDs, subnet IDs, security group IDs, database endpoint information and instance profile information through module inputs and outputs.

---

## Repository Structure

Infrastructure and application code are maintained together in a single GitHub repository.

**Repository:** [Highly-Available-3-Tier-Web-Application](https://github.com/SaivammsiBara/Highly-Available-3-Tier-Web-Application)

```text
Highly-Available-3-Tier-Web-Application/
│
├── .github/
│   └── workflows/
│       └── terraform-validation.yml
│
├── application/
│   ├── migrations/
│   ├── server.js
│   └── package.json
│
├── docs/
│   ├── architecture.png
│   └── screenshots/
│
├── environments/
│   └── dev/
│       ├── main.tf
│       ├── iam.tf
│       ├── providers.tf
│       ├── variables.tf
│       ├── outputs.tf
│       ├── versions.tf
│       └── .terraform.lock.hcl
│
├── modules/
│   ├── network/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── security/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── database/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   └── compute/
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
│
├── .gitignore
├── LICENSE
└── README.md
```

This tree shows the principal project files. The `.terraform.lock.hcl` file is maintained inside `environments/dev` and should be committed to maintain consistent provider selections.

Local Terraform state, saved plans, credentials, private keys and other sensitive generated files must not be committed.

---

## Deployment Guide

### Prerequisites

- AWS account and configured AWS CLI credentials/profile.
- Terraform installed.
- Git installed.
- IAM permissions for the resources defined by the Terraform configuration.
- Permission to assume the Terraform execution role configured in the provider.
- Access to the application source code and its required deployment configuration.

### 1. Clone the Repository

```bash
git clone https://github.com/SaivammsiBara/Highly-Available-3-Tier-Web-Application.git

cd Highly-Available-3-Tier-Web-Application
```

### 2. Format the Terraform Configuration

Run this command from the repository root so that Terraform formats the environment configuration and all modules.

```bash
terraform fmt -recursive
```

### 3. Enter the Development Environment

```bash
cd environments/dev
```

### 4. Initialize Terraform

```bash
terraform init
```

### 5. Validate the Configuration

```bash
terraform validate
```

### 6. Review the Deployment Plan

```bash
terraform plan -out=deployment.tfplan
```

Review the proposed resources and changes before applying.

### 7. Deploy

```bash
terraform apply deployment.tfplan
```

### 8. Retrieve Terraform Outputs

```bash
terraform output
```

Use the ALB DNS name from the Terraform output to access the deployed application.

> **Cost warning:** This repository provisions billable AWS resources, including NAT Gateways, RDS, EC2 and an ALB. Review costs before deployment and destroy the environment when it is no longer needed.

---

## Application Verification

The deployed application was tested through the public ALB and from an EC2 instance.

| Test | Observed Result |
|---|---|
| Storefront through ALB | HTTP `200 OK` |
| Products API | HTTP `200 OK`; nine products returned |
| Application service | `baraluxe.service` active and running |
| RDS instance | Status `available` |
| Database environment | `DB_HOST`, `DB_USER` and `DB_NAME` present |
| Demo checkout | Order confirmation generated |
| Order persistence | `BLX-1` found in the RDS `Orders` table |
| Order items | Four related records found in `OrderItems` |

### Database Persistence Evidence

A read-only query was executed from the application EC2 instance using the application's database connection configuration.

The result for order `BLX-1` was:

```json
{
  "orders": [
    {
      "OrderId": 1,
      "TotalAmount": "991.00"
    }
  ],
  "items": [
    {
      "item_count": 4
    }
  ]
}
```

This independently confirms that the order record and four associated order-item records were persisted in MySQL.

A dedicated screenshot of this query result is pending.

The storefront is a demonstration application. No real payment processing is implemented; use dummy information for demonstration orders.

---

## Resilience Testing

### EC2 Termination and Automatic Replacement

**Objective:** Verify that the Auto Scaling Group can recover its desired instance capacity after an EC2 instance is terminated.

**Procedure performed:**

1. The Auto Scaling Group was running two application instances across two Availability Zones.
2. One EC2 instance was manually terminated.
3. The Auto Scaling Group detected the reduction in healthy capacity.
4. A replacement EC2 instance was launched automatically.
5. The replacement instance reached `InService` and passed health checks.
6. The Auto Scaling Group restored its desired capacity of two healthy instances.

**Result:** Automatic EC2 replacement and recovery of the desired Auto Scaling Group capacity were demonstrated.

A fresh `curl` status-code test during instance termination and replacement is pending. Therefore, uninterrupted application accessibility during the replacement process is not claimed here.

### Multi-AZ Database Resilience

RDS was configured for Multi-AZ deployment. AWS manages the standby and failover mechanism.

The project verified that the RDS instance was available and that application data could be written and queried.

A forced RDS failover was not performed.

### Scaling Test Scope

The Auto Scaling Group's CPU target-tracking policy was configured with a 60% target.

A dedicated CPU-driven scale-out and scale-in load test was not independently demonstrated.

---

## Screenshots and Evidence

The following screenshots document the AWS infrastructure deployment and configuration.

### 1. Network Architecture

![VPC Overview](docs/screenshots/01-vpc-overview.png)

![VPC Subnets](docs/screenshots/02-vpc-subnets.png)

![Route Tables](docs/screenshots/03-route-tables.png)

![Internet Gateway](docs/screenshots/04-internet-gateway.png)

![NAT Gateway - AZ1](docs/screenshots/05-nat-gateway-az1.png)

![NAT Gateway - AZ2](docs/screenshots/06-nat-gateway-az2.png)

### 2. Security and Load Balancing

![Security Groups](docs/screenshots/07-security-groups.png)

![Application Load Balancer](docs/screenshots/08-application-load-balancer.png)

![Target Group Health](docs/screenshots/09-target-group-health.png)

### 3. Compute and Resilience

![Auto Scaling Group](docs/screenshots/10-auto-scaling-group.png)

![EC2 Resilience Test](docs/screenshots/11-ec2-resilience-test.png)

### 4. Database Infrastructure

![RDS Database](docs/screenshots/12-rds-database.png)

![RDS Subnet Group](docs/screenshots/13-rds-subnet-group.png)

**Evidence improvements pending:**

- Correct and update the architecture diagram to match the actual Terraform security-group, IAM and egress configuration.
- Capture the database query result for `BLX-1`.
- Capture the HTTP status-code loop during EC2 termination and the subsequent ASG/target-group recovery state.
- Verify the target-group health-check path and update its screenshot if necessary.
- Capture security-group inbound and outbound rules, rather than only the security-group list.
- Remove or obscure AWS account IDs in screenshots before publishing.

---

## Cost Management and Cleanup

This is a demonstration environment. Resources can incur charges while running, especially NAT Gateways, Multi-AZ RDS, EC2, the Application Load Balancer, public IPv4 addresses, data transfer and storage.

When evidence collection and testing are complete, destroy the Terraform-managed environment.

From `environments/dev`:

### 1. Generate a Destroy Plan

```bash
terraform plan -destroy -out=destroy.tfplan
```

### 2. Review the Plan

Make sure the plan contains the resources you intend to remove.

### 3. Destroy the Infrastructure

```bash
terraform apply destroy.tfplan
```

### 4. Verify Cleanup

Check the AWS console to confirm that billable resources have been removed.

**Data warning:** The current RDS configuration uses `skip_final_snapshot = true` and deletion protection is disabled. Destroying the database removes its data without creating a final snapshot. Export or back up anything you need before destruction.

**State warning:** Preserve the local Terraform state and backup files until cleanup has completed and you no longer need to manage or inspect the deployment. Do not commit state files, saved plans, `.tfvars`, credentials, private keys or environment files to GitHub.

---

## Known Limitations and Future Improvements

This project demonstrates a working learning and portfolio deployment, not a production-hardened e-commerce platform.

Potential improvements:

- Configure HTTPS using AWS Certificate Manager.
- Add a custom domain using Route 53.
- Configure remote Terraform state using S3 with appropriate state locking.
- Extend GitHub Actions with automated infrastructure deployment after validation.
- Pin application deployments to a specific Git commit.
- Configure Auto Scaling instance refresh.
- Add CloudWatch alarms for EC2, ALB and RDS.
- Add application-level CloudWatch logs and metrics.
- Perform load testing to demonstrate CPU-based scaling.
- Test and document RDS failover and database restore procedures.
- Review backup retention and recovery objectives.
- Add application authentication, input validation, rate limiting and production-grade error handling.
- Add real payment integration only with an appropriate payment provider and secure compliance design.

---

## Disclaimer

This is a hands-on cloud engineering and portfolio project. It demonstrates AWS infrastructure provisioning with Terraform, network design, Linux, EC2, load balancing, Auto Scaling, IAM, Systems Manager, RDS MySQL and application deployment.

The application is a demonstration storefront. It does not process real payments and should not be represented as a production-ready commerce platform.
