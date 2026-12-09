# Baraluxe – Highly Available 3-Tier AWS Infrastructure

**Infrastructure as Code | AWS | Terraform | Linux | Networking | Auto Scaling | RDS**

A highly available, scalable 3-tier AWS infrastructure built using Terraform. The project demonstrates AWS networking, infrastructure automation, load balancing, compute scaling, managed databases, IAM security and application deployment.

# Application Repository

Source code deployed on this infrastructure:

[View Application Source Code](https://github.com/SaivammsiBara/High-availability-3-tier-Application)



## 1. Project Overview

This project provisions the cloud infrastructure for the Baraluxe e-commerce application using Terraform.

The architecture separates the application into three logical layers:

- **Presentation layer:** Application Load Balancer distributes incoming HTTP traffic.
- **Application layer:** EC2 instances run the Node.js application in private subnets and are managed by an Auto Scaling Group.
- **Database layer:** Amazon RDS for MySQL provides managed relational database storage in private subnets with Multi-AZ deployment.

The infrastructure spans two Availability Zones to improve availability and resilience.

**Application repository:** [Baraluxe – 3-Tier Application](https://github.com/SaivammsiBara/High-availability-3-tier-Application.git)

## 2. Architecture

```mermaid

flowchart TB
    USERS(("Internet Users"))
    GITHUB["GitHub<br/>Baraluxe Application"]
    SSM["AWS Systems Manager<br/>Parameter Store"]
    CLOUDWATCH["Amazon CloudWatch<br/>Target Tracking Alarms"]

    subgraph AWS["AWS Cloud — ap-southeast-1"]
        IGW["Internet Gateway"]

        subgraph VPC["Baraluxe VPC — 10.6.0.0/16"]
            
            subgraph PUBLIC["Public Network Layer"]
                subgraph PUB_A["Availability Zone A"]
                    PUB1["Public Subnet<br/>10.6.0.0/24"]
                    NAT1["NAT Gateway A"]
                end

                subgraph PUB_B["Availability Zone B"]
                    PUB2["Public Subnet<br/>10.6.1.0/24"]
                    NAT2["NAT Gateway B"]
                end

                ALB["Application Load Balancer<br/>HTTP :80"]
            end

            subgraph APP["Private Application Layer"]
                ASG["EC2 Auto Scaling Group<br/>Min: 2 | Desired: 2 | Max: 4"]

                subgraph APP_A["Availability Zone A"]
                    EC2A["EC2 Instance A<br/>Amazon Linux 2023<br/>Node.js :3001"]
                end

                subgraph APP_B["Availability Zone B"]
                    EC2B["EC2 Instance B<br/>Amazon Linux 2023<br/>Node.js :3001"]
                end
            end

            subgraph DATABASE["Private Database Layer"]
                subgraph DB_A["Availability Zone A"]
                    PRIMARY[("RDS MySQL<br/>Primary Instance")]
                end

                subgraph DB_B["Availability Zone B"]
                    STANDBY[("RDS MySQL<br/>Standby Instance")]
                end
            end
        end

        IAM["EC2 IAM Instance Role<br/>SSM Parameter Access"]
    end

    USERS --> IGW
    IGW --> PUB1
    IGW --> PUB2
    PUB1 --> ALB
    PUB2 --> ALB
    ALB -->|"HTTP :3001"| EC2A
    ALB -->|"HTTP :3001"| EC2B

    ASG -.-> EC2A
    ASG -.-> EC2B

    EC2A -->|"MySQL :3306"| PRIMARY
    EC2B -->|"MySQL :3306"| PRIMARY

    PRIMARY <-->|"Multi-AZ synchronous replication"| STANDBY

    EC2A -->|"Outbound internet"| NAT1
    EC2B -->|"Outbound internet"| NAT2

    NAT1 --> PUB1
    NAT2 --> PUB2

    EC2A -.-> IAM
    EC2B -.-> IAM
    IAM -->|"Retrieve encrypted DB password"| SSM

    EC2A -.->|"Bootstrap: clone application"| GITHUB
    EC2B -.->|"Bootstrap: clone application"| GITHUB

    ASG -.-> CLOUDWATCH

    classDef public fill:#dbeafe,stroke:#2563eb,color:#1e3a8a
    classDef app fill:#dcfce7,stroke:#16a34a,color:#14532d
    classDef database fill:#fef3c7,stroke:#d97706,color:#78350f
    classDef security fill:#f3e8ff,stroke:#9333ea,color:#581c87
    classDef external fill:#f1f5f9,stroke:#64748b,color:#334155

    class ALB,PUB1,PUB2,NAT1,NAT2 public
    class EC2A,EC2B,ASG app
    class PRIMARY,STANDBY database
    class IAM,SSM security
    class USERS,GITHUB,CLOUDWATCH external

```

## 3. AWS Services Used

| AWS Service | Purpose |
|---|---|
| Amazon VPC | Isolated network environment |
| Public and Private Subnets | Network segmentation |
| Internet Gateway | Internet connectivity for public resources |
| NAT Gateways | Outbound internet access for private application instances |
| Application Load Balancer | Distributes application traffic |
| Amazon EC2 | Hosts the Node.js application |
| EC2 Auto Scaling | Maintains application instance capacity |
| Launch Template | Defines EC2 instance configuration |
| Amazon RDS MySQL | Managed relational database |
| AWS Systems Manager Parameter Store | Secure database password storage |
| AWS IAM | Role-based access control |
| Amazon CloudWatch | Auto Scaling target-tracking monitoring |
| Terraform | Infrastructure provisioning and management |

## 4. Network Design

**VPC configuration**

- Region: `ap-southeast-1` (Singapore)
- VPC CIDR: `10.6.0.0/16`
- Availability Zones: 2
- Public subnets: 2
- Private application subnets: 2
- Private database subnets: 2
- NAT Gateways: 2

**Subnet allocation**

| Subnet | CIDR | Purpose |
|---|---|---|
| Public AZ 1 | 10.6.0.0/24 | ALB and NAT Gateway |
| Public AZ 2 | 10.6.1.0/24 | ALB and NAT Gateway |
| App Private AZ 1 | 10.6.2.0/24 | Application EC2 |
| App Private AZ 2 | 10.6.3.0/24 | Application EC2 |
| DB Private AZ 1 | 10.6.4.0/24 | Database subnet |
| DB Private AZ 2 | 10.6.5.0/24 | Database subnet |

## 5. Compute and Auto Scaling

Application instances are launched using an EC2 Launch Template.

| Configuration | Value |
|---|---|
| AMI | Amazon Linux 2023 |
| Instance type | t3.micro |
| Application runtime | Node.js 20 |
| Application port | 3001 |
| Minimum capacity | 2 |
| Desired capacity | 2 |
| Maximum capacity | 4 |
| Health check type | ELB |
| CPU target tracking | 60% |

The Auto Scaling Group maintains the configured minimum and desired capacity.

A manual instance termination test was performed. Auto Scaling launched a replacement instance, and the target group recovered to two healthy application targets.

## 6. Load Balancing

An internet-facing Application Load Balancer distributes incoming HTTP traffic across the application instances.

- Listener: HTTP port 80
- Target group port: 3001
- Health check path: `/`
- Health check matcher: HTTP 200–399

The ALB security group permits inbound HTTP traffic. Application instances accept traffic on port 3001 only from the ALB security group.

## 7. Database Architecture

Amazon RDS for MySQL is used as the application's relational database.

| Configuration | Value |
|---|---|
| Engine | MySQL |
| Instance class | db.t3.micro |
| Storage | 20 GB gp3 |
| Deployment | Multi-AZ |
| Public access | Disabled |
| Storage encryption | Enabled |
| Backup retention | 1 day |
| Database name | BaraluxeDb |

Database credentials are generated using Terraform's ephemeral random password resource and stored in AWS Systems Manager Parameter Store as a SecureString.

EC2 retrieves the database password at runtime using its IAM role.

Database access is restricted to the application security group on port 3306.

## 8. Security Implementation

The project implements security controls at the network, compute and database layers.

- Application EC2 instances run in private subnets.
- RDS is not publicly accessible.
- ALB accepts HTTP traffic on port 80.
- Application traffic on port 3001 is permitted only from the ALB security group.
- Database traffic on port 3306 is permitted only from the application security group.
- EC2 uses an IAM instance role instead of embedded AWS access keys.
- IAM permissions for retrieving the database password are scoped to the specific SSM parameter.
- Database credentials are stored as an encrypted SSM SecureString.
- RDS storage encryption is enabled.

## 9. Terraform Project Structure

```text
Highly-available-3tier-Infra/
│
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
│
├── modules/
│   └── network/
│       ├── outputs.tf
│       └── variables.tf
│
├── .gitignore
└── README.md
```

Terraform configuration is separated by infrastructure component to improve readability and maintainability.

## 10. Deployment Instructions

### Prerequisites

- AWS account
- AWS CLI
- Terraform
- IAM permissions to assume the Baraluxe Terraform deployment role
- Access to the application GitHub repository

### Step 1: Clone the repository

```bash
git clone <YOUR_INFRASTRUCTURE_REPOSITORY_URL>
cd Highly-available-3tier-Infra/environments/dev
```

### Step 2: Initialize Terraform

```bash
terraform init
```

### Step 3: Format and validate

```bash
terraform fmt -recursive
terraform validate
```

### Step 4: Review the execution plan

```bash
terraform plan
```

### Step 5: Deploy infrastructure

```bash
terraform apply
```

Review the proposed changes before confirming deployment.

### Step 6: Access the application

Retrieve the ALB DNS name using:

```bash
terraform output
```

Open the ALB DNS address in a browser.

## 11. Database Initialization

After the application instances are running, connect to one EC2 instance through AWS Systems Manager Session Manager.

Run the database migrations once:

```bash
sudo -u baraluxe bash -c '
set -a
source /etc/baraluxe/baraluxe.env
set +a
cd /opt/baraluxe/app
node scripts/migrate.js
'
```

The migration script creates the required database tables and seeds the product records.

## 12. Testing and Validation

The following tests were successfully performed on the deployed infrastructure.

| Test | Result |
|---|---|
| Application access through ALB | Successful |
| Application target health | 2 healthy targets |
| Database migrations | Successful |
| Product API retrieval | Successful |
| Test order creation | HTTP 201 Created |
| EC2 instance termination test | Successful |
| Auto Scaling replacement | Successful |
| Target group recovery | 2 healthy targets |

**Application API validation**

- `GET /api/products` returned the product records from MySQL.
- `POST /api/orders` successfully created a test order.
- The order API returned HTTP 201 Created with order number `BLX-1`.

**Auto Scaling validation**

One application EC2 instance was manually terminated while the desired capacity remained at two. The Auto Scaling Group launched a replacement instance, which registered with the target group. The target group subsequently returned to two healthy targets.

Note: Instance replacement was tested; a CPU-triggered scale-out and scale-in event was not independently demonstrated.

## 13. Deployment Evidence

Screenshots from the actual AWS deployment can be added here.

Recommended evidence:

| Screenshot | What it demonstrates |
|---|---|
| VPC and subnet overview | Network architecture |
| ALB target group | Two healthy application targets |
| Auto Scaling Group | Desired capacity and instance replacement |
| RDS configuration | Multi-AZ and private database configuration |
| CloudWatch alarms | Target-tracking monitoring |
| Application homepage | Successful application deployment |
| Product API response | Database read operation |
| Order API response | Successful database write operation |

Suggested folder structure:

```text
screenshots/
├── vpc-network.png
├── alb-target-health.png
├── autoscaling.png
├── rds-multiaz.png
├── cloudwatch-alarms.png
├── application-homepage.png
├── product-api.png
└── order-api.png
```

Add the actual screenshots to the repository and link them here using relative Markdown paths.

## 14. Cost Considerations

This architecture uses resources that can generate ongoing AWS charges.

Important cost contributors include:

- NAT Gateways and their data processing charges
- RDS Multi-AZ deployment
- EC2 instances
- Application Load Balancer
- Elastic IP addresses

This is a demonstration environment. Destroy resources when they are no longer required.

The database is configured with `skip_final_snapshot = true` for this disposable environment. Destroying it does not preserve a final database snapshot.

## 15. Known Limitations and Future Improvements

Current limitations:

- HTTP is used instead of HTTPS.
- No custom domain or TLS certificate is configured.
- Terraform uses local state rather than a remote state backend.
- RDS final snapshots are skipped during destruction.
- CPU-based scale-out and scale-in behavior has not been independently load-tested.

Potential improvements:

- Configure HTTPS using AWS Certificate Manager.
- Add a custom domain using Amazon Route 53.
- Configure remote Terraform state using Amazon S3 and state locking.
- Implement CI/CD using GitHub Actions.
- Add additional CloudWatch application and infrastructure alarms.
- Perform load testing and validate CPU-based scaling behavior.
- Configure production-grade backup and recovery policies.

## 16. Cleanup

To avoid unnecessary AWS charges, destroy the infrastructure when it is no longer needed.

```bash
cd environments/dev
terraform destroy
```

Review the destruction plan carefully before confirming.

**Important:** Do not delete the IAM deployment user or role required for managing this infrastructure.

## 17. Disclaimer

This project is a hands-on learning and portfolio project demonstrating AWS infrastructure design, Terraform, Linux, networking, IAM, managed databases, load balancing and Auto Scaling.

It is not a production-ready deployment without additional security hardening, operational monitoring, backup and disaster recovery improvements.
