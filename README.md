# ELK Stack Deployment on AWS with Terraform

![Infrastructure as Code](https://img.shields.io/badge/IaC-Terraform-7B42BC?logo=terraform)
![Cloud](https://img.shields.io/badge/Cloud-AWS-FF9900?logo=amazon-aws)
![Docker](https://img.shields.io/badge/Container-Docker-2496ED?logo=docker)
![ELK Stack](https://img.shields.io/badge/Stack-ELK-005571?logo=elastic)
![OS](https://img.shields.io/badge/OS-Ubuntu%2022.04-E95420?logo=ubuntu)

---

## 1. Project Title

**Automated ELK Stack Provisioning on AWS EC2 using Terraform and Docker**

---

## 2. Project Overview

This project automates the end-to-end provisioning and deployment of a full **ELK Stack** (Elasticsearch, Logstash, Kibana) on **AWS EC2** using **Terraform** for infrastructure management and **Docker Compose** for containerised service orchestration. The entire setup — from EC2 instance creation to ELK service startup — is fully automated through Terraform's `user_data` bootstrapping mechanism, requiring zero manual SSH intervention after `terraform apply`.

---

## 3. Purpose of the Project

Centralised log management is a foundational requirement in any production-grade system. This project solves the following operational problems:

- **Manual infrastructure setup is error-prone and slow.** Terraform eliminates manual cloud console clicks by codifying every resource.
- **Running ELK directly on a host creates dependency conflicts.** Docker Compose isolates each ELK component in its own container with defined networking.
- **Repeatable environments are critical.** This codebase allows the full ELK environment to be torn down and rebuilt identically in minutes using `terraform destroy` and `terraform apply`.
- **Security configuration is often an afterthought.** This project codifies network access controls directly into the infrastructure definition via dynamic Security Group rules.

**Target use case:** Development, staging, or learning environments where a self-managed, single-node ELK stack is required on AWS.

---

## 4. Architecture Overview

```
┌──────────────────────────────────────────────────────────┐
│                        AWS Cloud                          │
│                                                          │
│   ┌──────────────────────────────────────────────────┐   │
│   │              Security Group (elk-sg)             │   │
│   │  Inbound: Port 22 (SSH), 5601 (Kibana),          │   │
│   │           9200 (Elasticsearch)                   │   │
│   │  Outbound: All traffic                           │   │
│   │                                                  │   │
│   │   ┌─────────────────────────────────────────┐   │   │
│   │   │        EC2 Instance (Ubuntu 22.04)       │   │   │
│   │   │        t2.micro  |  40 GB gp3            │   │   │
│   │   │                                          │   │   │
│   │   │   ┌──────────────────────────────────┐  │   │   │
│   │   │   │       Docker Compose (elk net)   │  │   │   │
│   │   │   │                                  │  │   │   │
│   │   │   │  ┌─────────────┐                 │  │   │   │
│   │   │   │  │Elasticsearch│ :9200           │  │   │   │
│   │   │   │  │  (single-   │                 │  │   │   │
│   │   │   │  │   node)     │                 │  │   │   │
│   │   │   │  └──────┬──────┘                 │  │   │   │
│   │   │   │         │ depends_on             │  │   │   │
│   │   │   │  ┌──────┴──────┐  ┌───────────┐ │  │   │   │
│   │   │   │  │  Logstash   │  │  Kibana   │ │  │   │   │
│   │   │   │  │   :5044     │  │   :5601   │ │  │   │   │
│   │   │   │  └─────────────┘  └───────────┘ │  │   │   │
│   │   │   └──────────────────────────────────┘  │   │   │
│   │   └─────────────────────────────────────────┘   │   │
│   └──────────────────────────────────────────────────┘   │
└──────────────────────────────────────────────────────────┘

Provisioning Flow:
Local Machine → terraform apply → AWS API → EC2 + SG Created
                                          → user_data.sh runs on boot
                                          → Docker + Docker Compose installed
                                          → docker-compose.yml written
                                          → ELK stack started (detached)
```

---

## 5. Complete Technology Stack

| Category | Technology | Version / Detail |
|---|---|---|
| Infrastructure as Code | Terraform | HCL (HashiCorp Configuration Language) |
| Cloud Provider | AWS (Amazon Web Services) | us-east-1 (configurable) |
| Compute | AWS EC2 | t2.micro, Ubuntu 22.04 LTS (Jammy) |
| Storage | AWS EBS | 40 GB, gp3 volume type |
| Networking | AWS Security Group | Dynamic ingress rules |
| Container Runtime | Docker (docker.io) | Installed via apt |
| Container Orchestration | Docker Compose | docker-compose (v1 CLI) |
| Log Ingestion | Elasticsearch | 9.2.3 (Elastic official image) |
| Log Processing | Logstash | 9.2.3 (Elastic official image) |
| Visualisation | Kibana | 9.2.3 (Elastic official image) |
| OS | Ubuntu Server 22.04 LTS | Canonical AMI (auto-resolved) |
| Scripting | Bash | user_data bootstrap script |

---

## 6. Repository Structure

```
ELK-TF-main/
├── main.tf          # Core infrastructure: AWS provider, Security Group, EC2 instance
├── variables.tf     # Input variables and local values (instance type, region, AMI filters)
├── outputs.tf       # Terraform outputs: EC2 public IP, Kibana URL, Elasticsearch URL
└── user_data.sh     # EC2 bootstrap script: installs Docker, writes docker-compose.yml, starts ELK
```

### File Descriptions

**`main.tf`**
The primary Terraform configuration file. Defines:
- The AWS provider pointing to the region set in `locals`.
- An `aws_security_group` resource (`elk-sg`) with **dynamic ingress blocks** for SSH (22), Kibana (5601), and Elasticsearch (9200), iterating over the `var.allowed_cidrs` list.
- A `data "aws_ami"` block that dynamically resolves the latest Canonical Ubuntu 22.04 LTS HVM AMI — no hardcoded AMI IDs.
- An `aws_instance` resource that assembles all the above: AMI, instance type, key pair, security group, EBS volume, and the `user_data` bootstrap script.

**`variables.tf`**
Defines Terraform `locals` (instance type, region, environment tag, derived bucket name, instance count, key name) and two `variable` blocks: `subnets` (list, drives instance count via `length()`) and `allowed_cidrs` (CIDR whitelist for security group ingress, defaults to `0.0.0.0/0`).

**`outputs.tf`**
Exposes three outputs post-apply: the EC2 public IP, the Kibana dashboard URL (`http://<ip>:5601`), and the Elasticsearch REST API URL (`http://<ip>:9200`).

**`user_data.sh`**
A Bash script executed automatically by EC2 on first boot. It: updates packages, installs `docker.io` and `docker-compose`, enables and starts the Docker service, creates `/opt/elk/`, writes a `docker-compose.yml` using a heredoc, and runs `docker-compose up -d` to start the full ELK stack in detached mode.

---

## 7. Features and Functionalities Implemented

- **Fully automated infrastructure provisioning** via Terraform — no manual AWS Console interaction required after initial configuration.
- **Dynamic Security Group rules** using Terraform's `dynamic` block to iterate over a CIDR list for each port, making access control flexible and DRY.
- **Automatic latest AMI resolution** via `data "aws_ami"` with owner and name filters, eliminating hardcoded AMI IDs that go stale.
- **Instance count scaling** driven by the number of subnets via `length(var.subnets)` in locals.
- **Zero-touch ELK bootstrap** via EC2 `user_data` — Docker and Docker Compose are installed, the compose file is written, and the stack is launched, all on first boot without SSH.
- **Three-service ELK stack** (Elasticsearch, Logstash, Kibana) running on a shared Docker bridge network (`elk`) with `depends_on` ordering.
- **gp3 EBS volume** (40 GB) for improved baseline throughput compared to the default gp2.
- **Structured Terraform outputs** to immediately surface access URLs after `terraform apply`.

---

## 8. Detailed DevOps and Cloud Implementation

### Infrastructure as Code (Terraform)

The project uses Terraform's declarative model to define the complete AWS infrastructure. Key IaC patterns used:

- **Locals block** for DRY configuration — instance type, region, environment, and derived values are centralised in `locals {}` rather than duplicated across files.
- **Dynamic blocks** for the security group ingress rules avoid repeating the same rule structure three times for three ports.
- **Data sources** (`data "aws_ami"`) query the AWS API at plan time to resolve the correct AMI, ensuring the latest patched Ubuntu image is always used.
- **`file()` function** in the EC2 resource loads `user_data.sh` from the module directory, keeping the compute resource definition clean.

### Networking and Security

- A dedicated `aws_security_group` is created and explicitly attached to the EC2 instance (not using the default VPC security group).
- Ingress is restricted by the `allowed_cidrs` variable — this can be set to a specific IP range at apply time instead of the default `0.0.0.0/0`.
- Egress is fully open (standard for outbound package installation and container image pulls).

### Compute

- EC2 instance uses `t2.micro` (free-tier eligible for development use).
- A user-supplied key pair (`linuxkey`) is referenced for SSH access.
- The instance is tagged with `Name = "ELK-Instance"` for AWS Console identification.

### Storage

- Root EBS volume is explicitly set to 40 GB with `gp3` volume type. This is necessary because the default 8 GB volume is insufficient for Docker images and Elasticsearch data.

---

## 9. CI/CD Pipeline Workflow

> **Note:** This repository does not include a CI/CD pipeline configuration (no `.github/workflows/`, no Jenkinsfile, no GitLab CI, no CircleCI config). The deployment is executed manually via the Terraform CLI. A recommended CI/CD integration is described in the [Future Enhancements](#25-future-enhancements) section.

**Current Manual Workflow:**

```
Developer Workstation
        │
        ▼
1. Edit Terraform files (.tf)
        │
        ▼
2. terraform init       ← Downloads AWS provider plugin
        │
        ▼
3. terraform fmt        ← Formats code to canonical style
        │
        ▼
4. terraform validate   ← Checks syntax and config validity
        │
        ▼
5. terraform plan       ← Shows execution plan (dry-run)
        │
        ▼
6. terraform apply      ← Provisions resources on AWS
        │
        ▼
7. EC2 boots → user_data.sh runs → ELK stack starts
        │
        ▼
8. Access via output URLs (Kibana / Elasticsearch)
```

---

## 10. Infrastructure Provisioning Details

| Resource | Configuration |
|---|---|
| AWS Provider | Region: `us-east-1` (via local) |
| Security Group | Name: `elk-sg`; Ports 22, 5601, 9200 inbound; 0.0.0.0/0 egress |
| AMI | Latest Ubuntu 22.04 LTS HVM, owner: `099720109477` (Canonical) |
| Instance Type | `t2.micro` |
| Instance Count | `length(var.subnets) * 2` (0 by default with empty subnets list) |
| Key Pair | `linuxkey` (must exist in target AWS account/region) |
| EBS Volume | 40 GB, `gp3` |
| Tags | `Name = "ELK-Instance"` |

> **Important:** The `subnets` variable defaults to an empty list `[]`, which makes `instance_count = 0`. You must pass at least one subnet to provision instances. See [Local Setup and Installation Instructions](#17-local-setup-and-installation-instructions).

---

## 11. Containerisation Details (Docker)

The `user_data.sh` script handles all Docker setup on the EC2 instance:

- Installs `docker.io` and `docker-compose` packages via `apt-get`.
- Enables the Docker service at boot via `systemctl enable docker`.
- Writes a `docker-compose.yml` to `/opt/elk/` using a heredoc.

**Docker Compose Services:**

| Service | Image | Port | Notes |
|---|---|---|---|
| `elasticsearch` | `docker.elastic.co/elasticsearch/elasticsearch:9.2.3` | 9200 | Single-node mode; JVM heap `-Xm512m` (note: typo present — see [Troubleshooting](#24-troubleshooting)) |
| `logstash` | `docker.elastic.co/logstash/logstash:9.2.3` | 5044 | Depends on Elasticsearch |
| `kibana` | `docker.elastic.co/kibana/kibana:9.2.3` | 5601 | Depends on Elasticsearch |

All three services share a single Docker bridge network named `elk`.

---

## 12. Orchestration Details (Kubernetes)

> **Not implemented.** This project does not use Kubernetes. Container orchestration is handled by Docker Compose running on a single EC2 instance.

---

## 13. Infrastructure as Code Details (Terraform)

### Files

| File | Purpose |
|---|---|
| `main.tf` | AWS provider, Security Group (dynamic blocks), AMI data source, EC2 instance |
| `variables.tf` | Locals (instance type, region, env, instance count, key name); Variables (subnets, allowed_cidrs) |
| `outputs.tf` | EC2 public IP, Kibana URL, Elasticsearch URL |

### Key Terraform Patterns Used

**Dynamic Blocks** — Security group ingress rules are generated dynamically from the `allowed_cidrs` list:
```hcl
dynamic "ingress" {
  for_each = var.allowed_cidrs
  content {
    from_port   = 5601
    to_port     = 5601
    protocol    = "tcp"
    cidr_blocks = [ingress.value]
  }
}
```

**Data Source for AMI** — Resolves the latest Ubuntu 22.04 AMI at plan time:
```hcl
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}
```

**Locals for Centralised Config:**
```hcl
locals {
  instance_type  = "t2.micro"
  region         = "us-east-1"
  instance_count = length(var.subnets) * 2
}
```

---

## 14. Monitoring and Logging Implementation

> **Partial implementation.** The ELK stack itself (Elasticsearch + Logstash + Kibana) is a monitoring and log aggregation platform. However, this repository does not configure any log shippers (e.g., Filebeat, Fluentd), Logstash pipelines, Elasticsearch index patterns, or Kibana dashboards. The ELK services are deployed and accessible, but log ingestion pipelines are not configured in this codebase.

---

## 15. Security Implementations and Best Practices

**Implemented:**
- Dedicated Security Group (`elk-sg`) with explicit port allowlisting — only ports 22, 5601, and 9200 are open for inbound traffic.
- `allowed_cidrs` variable enables restriction of inbound access to specific IP ranges instead of `0.0.0.0/0`.
- Dynamic ingress blocks ensure rule definitions are consistent and non-repetitive.
- AMI is resolved dynamically from Canonical's official owner ID (`099720109477`), avoiding unverified third-party AMIs.

**Not implemented / Known gaps:**
- Default `allowed_cidrs` is `0.0.0.0/0` — in production, this should be set to a specific management IP or VPN CIDR.
- No HTTPS/TLS configured for Kibana or Elasticsearch endpoints.
- No Elasticsearch authentication (X-Pack security) configured.
- No VPC, private subnet, or NAT Gateway — the EC2 instance is in the default VPC with a public IP.
- No IAM instance profile or role attached to the EC2 instance.
- The `key_name` value (`linuxkey`) is hardcoded in locals rather than passed as a variable.

---

## 16. Prerequisites

Before deploying this project, ensure the following are in place:

- **AWS Account** with programmatic access (Access Key ID and Secret Access Key)
- **AWS CLI** installed and configured (`aws configure`)
- **Terraform CLI** v1.0 or above installed ([Install Terraform](https://developer.hashicorp.com/terraform/install))
- **AWS EC2 Key Pair** named `linuxkey` created in the `us-east-1` region (or update `key_name` in `variables.tf`)
- **Sufficient IAM permissions** to create EC2 instances, Security Groups, and query AMIs
- **Internet access** on the provisioned EC2 instance (to pull Docker images from the Elastic registry)

---

## 17. Local Setup and Installation Instructions

### Step 1: Clone the Repository

```bash
git clone https://github.com/<your-username>/ELK-TF.git
cd ELK-TF
```

### Step 2: Configure AWS Credentials

```bash
aws configure
# Enter: AWS Access Key ID, Secret Access Key, Region (us-east-1), Output format (json)
```

### Step 3: Update Key Pair Name (if needed)

In `variables.tf`, update the `key_name` local if your EC2 key pair has a different name:
```hcl
locals {
  key_name = "your-key-pair-name"   # must exist in us-east-1
}
```

### Step 4: Initialise Terraform

```bash
terraform init
```

### Step 5: (Optional) Restrict Access CIDRs

To limit access to your IP instead of the world:
```bash
# Replace with your actual public IP
terraform apply -var='allowed_cidrs=["YOUR.IP.ADDRESS/32"]'
```

---

## 18. Environment Variables and Configuration Requirements

This project does not use shell environment variables or `.env` files. All configuration is managed through Terraform locals and variables.

| Parameter | Location | Default | Description |
|---|---|---|---|
| `region` | `variables.tf` (local) | `us-east-1` | AWS region for deployment |
| `instance_type` | `variables.tf` (local) | `t2.micro` | EC2 instance size |
| `key_name` | `variables.tf` (local) | `linuxkey` | EC2 key pair name |
| `subnets` | `variables.tf` (variable) | `[]` | List of subnets (drives instance count) |
| `allowed_cidrs` | `variables.tf` (variable) | `["0.0.0.0/0"]` | CIDR blocks for SG ingress |

> **Critical:** The `subnets` variable defaults to an empty list, which results in `instance_count = 0`. You must provide at least one subnet to create an instance:
> ```bash
> terraform apply -var='subnets=["subnet-xxxxxxxx"]'
> ```
> Alternatively, override `instance_count` by hardcoding it in `variables.tf` locals.

---

## 19. Build Instructions

There is no application build step in this project. The "build" is Terraform planning and applying infrastructure.

```bash
# Format code
terraform fmt

# Validate configuration
terraform validate

# Preview changes
terraform plan -var='subnets=["subnet-xxxxxxxx"]'
```

---

## 20. Test Execution Instructions

> **Note:** This repository does not include automated tests (no Terratest, no Terraform test framework files, no shell test scripts). Manual validation steps are provided in the [Verification Steps](#22-verification-steps) section.

For future test integration, consider:
- **Terratest** (Go) for integration testing of Terraform modules
- **`terraform validate`** as a lightweight syntax check in CI

---

## 21. Deployment Instructions

### Full Deployment

```bash
# 1. Initialise providers
terraform init

# 2. Preview the execution plan
terraform plan -var='subnets=["subnet-xxxxxxxx"]'

# 3. Apply infrastructure
terraform apply -var='subnets=["subnet-xxxxxxxx"]' -auto-approve
```

Terraform will output:
```
Outputs:
ec2_public_ip      = "xx.xx.xx.xx"
kibana_url         = "http://xx.xx.xx.xx:5601"
elasticsearch_url  = "http://xx.xx.xx.xx:9200"
```

### Teardown

```bash
terraform destroy -var='subnets=["subnet-xxxxxxxx"]' -auto-approve
```

---

## 22. Verification Steps

After `terraform apply` completes, wait approximately **3–5 minutes** for the EC2 instance to boot and for Docker Compose to pull and start all images.

### Verify Elasticsearch

```bash
curl http://<ec2_public_ip>:9200
# Expected: JSON response with cluster name, version, tagline
```

### Verify Kibana

Open in a browser:
```
http://<ec2_public_ip>:5601
```
Expected: Kibana welcome screen or login page.

### Verify via SSH

```bash
ssh -i ~/.ssh/linuxkey.pem ubuntu@<ec2_public_ip>

# Check Docker containers
sudo docker ps

# Expected output: 3 running containers (elasticsearch, logstash, kibana)

# Check logs
sudo docker-compose -f /opt/elk/docker-compose.yml logs --tail=50
```

---

## 23. Screenshots

> Screenshots are not included in this repository. Add the following after deployment:

| Screenshot | Description |
|---|---|
| `screenshots/terraform-apply-output.png` | Terminal showing `terraform apply` completion and output values |
| `screenshots/kibana-dashboard.png` | Kibana welcome screen accessible at port 5601 |
| `screenshots/elasticsearch-response.png` | Browser or curl output from port 9200 |
| `screenshots/docker-ps-output.png` | SSH terminal showing 3 running Docker containers |

---

## 24. Troubleshooting

### Instance count is 0 — no EC2 created
**Cause:** `subnets` variable defaults to `[]`, so `length([]) * 2 = 0`.
**Fix:** Pass at least one subnet ID:
```bash
terraform apply -var='subnets=["subnet-xxxxxxxx"]'
```

### `key_name = linuxkey` causes Terraform error
**Cause:** `linuxkey` in locals is not quoted — it is treated as an undefined variable reference, not the string `"linuxkey"`.
**Fix:** Update `variables.tf`:
```hcl
key_name = "linuxkey"   # Add quotes
```

### Elasticsearch JVM memory flags are incorrect
**Cause:** `user_data.sh` sets `-Xm512m` instead of `-Xms512m -Xmx512m`. This will cause Elasticsearch to fail to start.
**Fix:** Update in `user_data.sh`:
```yaml
- ES_JAVA_OPTS=-Xms512m -Xmx512m
```

### Outputs reference `.public_ip` on a count-based resource
**Cause:** `outputs.tf` references `aws_instance.elk.public_ip` but when `count > 1`, Terraform requires index notation (`aws_instance.elk[0].public_ip` or `aws_instance.elk[*].public_ip`).
**Fix:** Update `outputs.tf` to use splat or index:
```hcl
output "ec2_public_ip" {
  value = aws_instance.elk[*].public_ip
}
```

### ELK services not accessible after apply
**Cause:** `user_data.sh` runs asynchronously — services take 3–5 minutes to become available after Terraform reports `Apply complete`.
**Fix:** Wait and retry. SSH into the instance and run `sudo docker ps` to monitor startup progress.

### Cannot SSH into instance
**Cause:** The key pair name in `variables.tf` locals does not match an existing key pair in the target AWS region/account.
**Fix:** Verify with `aws ec2 describe-key-pairs --region us-east-1` and update `key_name` accordingly.

---

## 25. Future Enhancements

- **Fix known bugs:** Quote `key_name` in locals; correct JVM heap flags; update outputs for count-based resource indexing.
- **CI/CD Pipeline:** Add a GitHub Actions workflow to run `terraform fmt`, `terraform validate`, and optionally `terraform plan` on every pull request.
- **Remote State:** Configure Terraform backend with S3 + DynamoDB for state locking and team collaboration.
- **Filebeat Integration:** Add a Filebeat container or agent to ship system/application logs into Logstash.
- **Logstash Pipeline Config:** Mount a `logstash.conf` pipeline configuration into the Logstash container via Docker volume.
- **Security Hardening:** Enable Elasticsearch X-Pack security (TLS + authentication), restrict `allowed_cidrs` by default, place EC2 in a private subnet behind a bastion host.
- **Parameterise ELK version:** Move `9.2.3` to a Terraform variable for easier version management.
- **Terraform Modules:** Refactor into reusable modules (networking, compute, ELK config).
- **Kubernetes Migration:** Migrate ELK to an EKS cluster with Helm charts for production-grade orchestration.
- **Monitoring:** Add Prometheus + Grafana for infrastructure-level metrics alongside ELK log data.
- **Terraform Workspace Support:** Use workspaces to support multiple environments (dev, staging, prod) from the same codebase.

---

## 26. Learning Outcomes and Key Takeaways

- **Terraform fundamentals:** Providers, resources, data sources, locals, variables, outputs, and the `dynamic` block for iterative resource configuration.
- **AWS core services:** EC2 instance lifecycle, Security Group configuration, EBS volume types, AMI resolution via data sources.
- **EC2 bootstrapping:** Using `user_data` to automate post-launch configuration without a configuration management tool.
- **Docker Compose:** Defining multi-container applications, inter-service networking, `depends_on` ordering, and running services in detached mode.
- **ELK Stack Architecture:** Understanding the role of each component — Elasticsearch (storage/search), Logstash (ingestion/transformation), Kibana (visualisation).
- **Infrastructure as Code principles:** Repeatability, idempotency, version control for infrastructure, separation of configuration from logic.
- **Security group design:** Port-specific ingress rules, principle of least privilege (in structure, even if defaults are permissive).
- **Debugging IaC:** Identifying type errors (`linuxkey` unquoted), logic bugs (zero instance count), and runtime bugs (JVM flag typos) in Terraform and shell scripts.

---

## 27. DevOps Skills Demonstrated

| Skill Area | Evidence in this Repository |
|---|---|
| Infrastructure as Code | Full AWS stack defined in HCL — no manual console provisioning |
| Cloud Provisioning (AWS) | EC2, Security Groups, EBS, AMI data source, key pairs |
| Terraform Patterns | Data sources, locals, dynamic blocks, count-based scaling, `file()` function |
| Containerisation | Docker Compose with 3-service ELK stack, shared bridge network |
| Bash Scripting | EC2 bootstrap script for package installation and service startup |
| Networking/Security | Security group design with dynamic CIDR-based ingress rules |
| Log Management | ELK Stack deployment (Elasticsearch, Logstash, Kibana) |
| Repeatability | Full destroy-and-redeploy in minutes via `terraform destroy` + `terraform apply` |

---

## 28. Resume-Ready Project Highlights

- Automated end-to-end provisioning of an ELK Stack (Elasticsearch, Logstash, Kibana) on AWS EC2 using Terraform, eliminating all manual infrastructure setup.
- Wrote Terraform configuration using dynamic blocks, data sources, and locals to create reusable, DRY infrastructure definitions for Security Groups and EC2 resources.
- Implemented dynamic AMI resolution via Terraform `data "aws_ami"` to always deploy the latest Canonical Ubuntu 22.04 LTS image without hardcoded AMI IDs.
- Automated EC2 post-launch configuration using a Bash `user_data` bootstrap script that installs Docker, writes a Docker Compose manifest, and starts the ELK stack on first boot — zero SSH interaction required.
- Deployed a three-service containerised ELK stack using Docker Compose with inter-container networking, `depends_on` ordering, and gp3 EBS-backed storage (40 GB).
- Designed parameterised infrastructure with `allowed_cidrs` variable to control Security Group ingress rules, demonstrating least-privilege network security principles.
- Exposed Terraform outputs for post-deploy access URLs (Kibana `:5601`, Elasticsearch `:9200`), enabling immediate infrastructure verification without manual console navigation.

---


## 29. Author

**Bikramjit Roy**

DevOps & Cloud Engineering Enthusiast passionate about automation, CI/CD, cloud-native practices, and building reliable software delivery pipelines.

GitHub: https://github.com/Bikramjit2212



---

> *This project was built as a hands-on demonstration of Infrastructure as Code, AWS cloud provisioning, and container-based log management deployment — core competencies for a Junior DevOps / Cloud Engineer role.*
