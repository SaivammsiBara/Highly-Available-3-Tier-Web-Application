# Baraluxe — Highly Available 3-Tier AWS Web Application

**Infrastructure as Code · AWS · Terraform · Linux · Networking · EC2 · Auto Scaling · ALB · RDS · Node.js**

Baraluxe is a cloud-hosted e-commerce demonstration application deployed on a three-tier AWS architecture. Terraform provisions the infrastructure across two Availability Zones in Singapore (`ap-southeast-1`). The project demonstrates network segmentation, private application and database tiers, load balancing, EC2 Auto Scaling, managed MySQL, IAM-based secret retrieval, automated instance bootstrap, database migrations, and failure-recovery testing.

> **Project status:** The storefront and products API were tested. Demo order `BLX-1` was independently verified in Amazon RDS with four associated order items. An EC2 termination test demonstrated automatic replacement by the Auto Scaling Group.

## Table of contents

- [Project overview](#project-overview)
- [Architecture](#architecture)
- [AWS services](#aws-services)
- [Network design](#network-design)
- [Application and compute tier](#application-and-compute-tier)
- [Database design](#database-design)
- [Security controls](#security-controls)
- [Repository structure](#repository-structure)
- [Deployment guide](#deployment-guide)
- [Application verification](#application-verification)
- [Resilience test](#resilience-test)
- [Screenshots and evidence](#screenshots-and-evidence)
- [Cost management and cleanup](#cost-management-and-cleanup)
- [Known limitations and future improvements](#known-limitations-and-future-improvements)

## Project overview

The architecture separates the application into three logical tiers:

1. **Presentation tier:** An internet-facing Application Load Balancer (ALB) receives HTTP requests and forwards them to application instances.
2. **Application tier:** Amazon EC2 instances run the Node.js/Express application in private subnets. An Auto Scaling Group maintains desired capacity across two Availability Zones.
3. **Database tier:** Amazon RDS for MySQL runs in private database subnets with Multi-AZ deployment.

EC2 instances retrieve the database password from AWS Systems Manager Parameter Store using an attached IAM instance role. Versioned SQL migrations initialize the database schema.

### Project facts

| Item | Deployed configuration |
|---|---|
| Cloud provider | AWS |
| Region | `ap-southeast-1` (Singapore) |
| VPC CIDR | `10.6.0.0/16` |
| Availability Zones | `ap-southeast-1a`, `ap-southeast-1b` |
| Subnets | 2 public, 2 private application, 2 private database |
| Application | Node.js 20 / Express |
| Compute | EC2 `t3.micro` |
| Load balancer | Internet-facing Application Load Balancer |
| Application port | `3001` |
| Database | Amazon RDS for MySQL, `db.t3.micro`, Multi-AZ |
| Infrastructure as Code | Terraform |

## Architecture

```mermaid
flowchart TB
    U[Internet users] --> IGW[Internet Gateway]
    IGW --> ALB[Public Application Load Balancer<br/>HTTP :80]
    subgraph AWS[AWS Region: ap-southeast-1]
      subgraph VPC[VPC: 10.6.0.0/16]
        subgraph AZA[Availability Zone ap-southeast-1a]
          PUBA[Public subnet<br/>10.6.0.0/24]
          APPA[Private app subnet<br/>10.6.2.0/24]
          DBA[Private DB subnet<br/>10.6.4.0/24]
          NAT_A[NAT Gateway A]
          EC2A[EC2 app instance<br/>Node.js :3001]
        end
        subgraph AZB[Availability Zone ap-southeast-1b]
          PUBB[Public subnet<br/>10.6.1.0/24]
          APPB[Private app subnet<br/>10.6.3.0/24]
          DBB[Private DB subnet<br/>10.6.5.0/24]
          NAT_B[NAT Gateway B]
          EC2B[EC2 app instance<br/>Node.js :3001]
        end
        ALB --> EC2A
        ALB --> EC2B
        EC2A -->|MySQL :3306| RDS[(RDS MySQL primary)]
        EC2B -->|MySQL :3306| RDS
        RDS -. Multi-AZ managed standby .-> STANDBY[(Standby in another AZ)]
        PUBA --- NAT_A
        PUBB --- NAT_B
        EC2A --> NAT_A
        EC2B --> NAT_B
      end
      SSM[Systems Manager Parameter Store<br/>SecureString]
      IAM[EC2 instance role]
      EC2A --> IAM
      EC2B --> IAM
      IAM -->|Read database secret| SSM
    end
    GH[GitHub repository] -. Instance bootstrap clones application .-> EC2A
    GH -. Instance bootstrap clones application .-> EC2B
```

This is a logical architecture view. RDS Multi-AZ replication and failover are managed by AWS; the standby is not an application read target.

## AWS services

| Service | Role |
|---|---|
| Amazon VPC | Isolated network for the application |
| Public and private subnets | Separate internet-facing, application and database resources |
| Internet Gateway | Internet connectivity for public resources |
| NAT Gateways | Outbound internet access from private application subnets |
| Application Load Balancer | Distributes HTTP traffic to application instances |
| Amazon EC2 | Runs the Node.js application |
| EC2 Auto Scaling | Maintains application capacity and replaces unhealthy instances |
| EC2 Launch Template | Defines instance configuration and bootstrap |
| Amazon RDS for MySQL | Managed relational database |
| Systems Manager Parameter Store | Stores the database password as an encrypted SecureString |
| AWS IAM | Grants EC2 permission to retrieve the database secret and use Systems Manager |
| Amazon CloudWatch | Supports Auto Scaling target tracking and monitoring |
| Terraform | Provisions and manages AWS infrastructure |
| GitHub | Hosts infrastructure and application source code |

## Network design

- Region: `ap-southeast-1`
- VPC CIDR: `10.6.0.0/16`
- Availability Zones: 2
- Public subnets: 2
- Private application subnets: 2
- Private database subnets: 2
- NAT Gateways: 2

| Tier | Availability Zone | CIDR | Purpose |
|---|---|---|---|
| Public | `ap-southeast-1a` | `10.6.0.0/24` | ALB and NAT Gateway |
| Public | `ap-southeast-1b` | `10.6.1.0/24` | ALB and NAT Gateway |
| Private application | `ap-southeast-1a` | `10.6.2.0/24` | Application EC2 |
| Private application | `ap-southeast-1b` | `10.6.3.0/24` | Application EC2 |
| Private database | `ap-southeast-1a` | `10.6.4.0/24` | RDS subnet group |
| Private database | `ap-southeast-1b` | `10.6.5.0/24` | RDS subnet group |

The ALB is internet-facing and uses public subnets. Application instances run in private application subnets. RDS is deployed in private database subnets with public access disabled.

## Application and compute tier

The application is a Node.js 20 / Express service listening on port `3001`.

| Setting | Configuration |
|---|---|
| Operating system | Amazon Linux 2023 |
| EC2 instance type | `t3.micro` |
| Runtime | Node.js 20 |
| Application port | `3001` |
| Auto Scaling minimum / desired / maximum | 2 / 2 / 4 |
| Health check type | ELB |
| CPU target tracking | 60% |
| ALB listener | HTTP :80 |
| Target group port | `3001` |
| Health check path | `/` |
| Health check matcher | `200–399` |

The launch template uses EC2 user data to install the runtime and dependencies, retrieve the application source from this repository, configure the application environment, run database migrations and register the application as a systemd service. The Auto Scaling Group spans both private application subnets.

## Database design

Amazon RDS for MySQL provides persistent application data storage.

| Setting | Configuration |
|---|---|
| Engine | MySQL |
| Instance class | `db.t3.micro` |
| Allocated storage | 20 GB gp3 |
| Deployment | Multi-AZ |
| Public access | Disabled |
| Storage encryption | Enabled |
| Backup retention | 1 day |
| Database name | `BaraluxeDb` |

The application schema includes `Customers`, `Products`, `Orders` and `OrderItems`. SQL migration scripts create the schema and seed the product catalogue. The migration runner tracks applied migrations and uses a MySQL advisory lock to avoid concurrent migrations.

### Database credential flow

1. Terraform generates the database password.
2. The password is stored in Systems Manager Parameter Store as a SecureString.
3. The EC2 instance role is allowed to retrieve the specific parameter.
4. Application bootstrap retrieves the password and writes the protected application environment file.
5. The Node.js application uses the environment configuration to connect to RDS.

The database password is not stored in the Git repository.

## Security controls

- Application EC2 instances run in private subnets.
- RDS is private and has public access disabled.
- The ALB accepts inbound HTTP traffic on port `80`.
- Application traffic on port `3001` is restricted to the ALB security group.
- Database traffic on port `3306` is restricted to the application security group.
- EC2 uses an IAM instance role instead of embedded AWS access keys.
- Permission to retrieve the database password is scoped to the relevant SSM parameter.
- The database password is stored as an encrypted SecureString.
- RDS storage encryption is enabled.
- The EC2 launch template requires IMDSv2.

**Security note:** The demonstration currently uses HTTP rather than HTTPS. This is not a production-ready configuration without TLS, domain, application hardening and operational controls.

## Repository structure

The infrastructure and application are maintained in the same GitHub repository.

```text
Highly-Available-3-Tier-Web-Application/
├── application/
│   ├── db.js
│   ├── server.js
│   ├── index.html
│   ├── package.json
│   ├── package-lock.json
│   ├── migrations/
│   └── scripts/
│       └── migrate.js
├── environments/
│   └── dev/
│       ├── alb.tf
│       ├── auto-scaling.tf
│       ├── iam.tf
│       ├── internet-gateway.tf
│       ├── launch-template.tf
│       ├── listeners.tf
│       ├── nat-gateways.tf
│       ├── outputs.tf
│       ├── password.tf
│       ├── providers.tf
│       ├── rds.tf
│       ├── security-groups.tf
│       ├── ssm-parameters.tf
│       ├── subnets.tf
│       ├── target-groups.tf
│       ├── variables.tf
│       ├── versions.tf
│       ├── vpc-route-associations.tf
│       ├── vpc-route-tables.tf
│       └── vpc.tf
├── modules/
│   └── network/
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       └── versions.tf
├── .gitignore
└── README.md
```

This tree shows principal project files. Local Terraform state, saved plans, credentials and other generated or sensitive files must not be committed.

## Deployment guide

### Prerequisites

- AWS account and configured AWS CLI credentials/profile.
- Terraform installed.
- Git installed.
- IAM permissions for the resources defined by the Terraform configuration.
- Access to the GitHub repository.

### 1. Clone the repository

```bash
git clone https://github.com/SaivammsiBara/Highly-Available-3-Tier-Web-Application.git
cd Highly-Available-3-Tier-Web-Application
```

### 2. Enter the development environment

```bash
cd environments/dev
```

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Format and validate

```bash
terraform fmt -recursive
terraform validate
```

### 5. Review the deployment plan

```bash
terraform plan -out=deploy.tfplan
```

Review the proposed resources and changes before applying.

### 6. Deploy

```bash
terraform apply deploy.tfplan
```

### 7. Retrieve Terraform outputs

```bash
terraform output
```

Use the ALB DNS name from the AWS console or the relevant Terraform output, if declared, to open the application.

> **Cost warning:** This repository provisions billable AWS resources, including NAT Gateways, RDS, EC2 and an ALB. Review costs before deployment and destroy the environment when it is no longer needed.

## Application verification

The deployed application was tested through the public ALB and from an EC2 instance through Systems Manager.

| Test | Observed result |
|---|---|
| Storefront through ALB | HTTP `200 OK` |
| Products API | HTTP `200 OK`; nine product records returned |
| Application service | `baraluxe.service` active and running |
| RDS instance | Status `available` |
| Database environment | `DB_HOST`, `DB_USER` and `DB_NAME` present |
| Demo checkout | Order confirmation generated |
| Order persistence | `BLX-1` found in the RDS `Orders` table |
| Order items | Four related records found in `OrderItems` |

### Database persistence evidence

A read-only query was executed from the application EC2 instance using the application's database module. The result for order `BLX-1` was:

```json
{
  "orders": [
    {
      "OrderId": 1,
      "TotalAmount": "832.00"
    }
  ],
  "items": [
    {
      "item_count": 4
    }
  ]
}
```

This independently confirms that the order record and four associated order-item records were persisted in MySQL. The storefront is a demo application. No real payment processing is implemented; use dummy information for demonstration orders.

## Resilience test

### EC2 termination and automatic replacement

**Objective:** Verify that the Auto Scaling Group can recover its desired instance capacity after an EC2 instance is terminated.

**Procedure performed:**

1. The Auto Scaling Group was running two application instances across two Availability Zones.
2. One EC2 instance was manually terminated.
3. The Auto Scaling Group detected the unhealthy/reduced capacity.
4. A replacement EC2 instance was launched automatically.
5. The replacement instance reached `InService` and `Healthy`.
6. The other application instance remained `InService` and `Healthy`.

**Observed Auto Scaling Group state after replacement:**

| Instance | Lifecycle state | Health |
|---|---|---|
| `i-0277d11bb4c63cad9` | `InService` | `Healthy` |
| `i-062a57c7f9c1441a8` | `InService` | `Healthy` |
| Terminated instance `i-02a8274f5def85e18` | `Terminating` at observation time | `Unhealthy` |

**Result:** The replacement instance was healthy and the Auto Scaling Group had restored two healthy in-service instances.

**Scope of this test:** This validates EC2 instance replacement by Auto Scaling. It does not, by itself, prove uninterrupted end-user availability during replacement. A post-replacement ALB request and target-health check should be captured as additional evidence if performed.

### Multi-AZ database resilience

RDS was configured for Multi-AZ deployment. AWS manages the standby and failover mechanism. The project verified that the RDS instance was available and that application data could be written and queried. A forced RDS failover was **not** performed as part of this test.

### Scaling test scope

The Auto Scaling Group's CPU target-tracking policy was configured with a 60% target. A CPU-driven scale-out/scale-in load test was not independently demonstrated.

## Cost management and cleanup

This is a demonstration environment. Resources can incur charges while running, especially NAT Gateways and data processing, Multi-AZ RDS, EC2, the Application Load Balancer, public IPv4 addresses/Elastic IPs where applicable, data transfer and storage.

When evidence collection and testing are complete, destroy the Terraform-managed environment. From `environments/dev`:

```bash
terraform plan -destroy -out=destroy.tfplan
```

Review the plan carefully. If it is correct and you are ready to remove the environment:

```bash
terraform apply destroy.tfplan
```

Verify in the AWS console that billable resources have been removed.

**Data warning:** The current RDS configuration uses `skip_final_snapshot = true` and deletion protection is disabled. Destroying the database removes its data without creating a final snapshot. Export or back up anything you need before destruction.

**State warning:** Preserve the local Terraform state and backup files until cleanup has completed and you no longer need to manage or inspect the deployment. Do not commit Terraform state, saved plans, `.tfvars`, credentials, private keys or environment files to GitHub.

## Screenshots and evidence

The following screenshots document the deployed AWS infrastructure and its configuration.

### Network Architecture

![VPC Overview](docs/screenshots/01-vpc-overview.png)

![VPC Subnets](docs/screenshots/02-vpc-subnets.png)

![Route Tables](docs/screenshots/03-route-tables.png)

![Internet Gateway](docs/screenshots/04-internet-gateway.png)

![NAT Gateway - AZ1](docs/screenshots/05-nat-gateway-az1.png)

![NAT Gateway - AZ2](docs/screenshots/06-nat-gateway-az2.png)

### Security and Load Balancing

![Security Groups](docs/screenshots/07-security-groups.png)

![Application Load Balancer](docs/screenshots/08-application-load-balancer.png)

![Target Group Health](docs/screenshots/09-target-group-health.png)

### Compute and Resilience

![Auto Scaling Group](docs/screenshots/10-auto-scaling-group.png)

![EC2 Resilience Test](docs/screenshots/11-ec2-resilience-test.png)

### Database Infrastructure

![RDS Database](docs/screenshots/12-rds-database.png)

![RDS Subnet Group](docs/screenshots/13-rds-subnet-group.png)


## Known limitations and future improvements

This project demonstrates a working learning/portfolio deployment, not a production-hardened e-commerce platform.

Potential improvements:

- Configure HTTPS using AWS Certificate Manager.
- Add a custom domain using Route 53.
- Configure a remote Terraform state backend with appropriate state locking.
- Add a CI/CD pipeline using GitHub Actions.
- Add application-level CloudWatch logs, metrics and alarms.
- Perform load testing to demonstrate CPU-based scaling.
- Test and document RDS failover and recovery procedures in a controlled environment.
- Review backup retention and recovery objectives.
- Add application authentication, input validation, rate limiting and production-grade error handling as needed.
- Add real payment integration only with an appropriate payment provider and secure compliance design.

## Disclaimer

This is a hands-on cloud engineering and portfolio project. It demonstrates AWS infrastructure provisioning with Terraform, network design, Linux, EC2, load balancing, Auto Scaling, IAM, Systems Manager, RDS MySQL and application deployment. The application is a demonstration storefront. It does not process real payments and should not be represented as a production-ready commerce platform.
