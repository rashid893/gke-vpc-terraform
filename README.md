# GKE Autopilot Blue-Green Deployment with Terraform

This repository demonstrates a **production-style DevOps setup** on **Google Cloud** using:

- **GKE Autopilot Cluster** (private)
- **Terraform** for Infrastructure as Code (IaC)
- **Blue-Green Deployment Strategy** on Kubernetes
- Custom **VPC, Subnet, and NAT**

This setup is suitable for **development, staging, and production environments**.

---

## 🛠 Features

- **Terraform-managed infrastructure**:
  - VPC, Subnets, Cloud Router, NAT
  - GKE Autopilot Cluster
  - Workload Identity enabled
- **Kubernetes Blue-Green Deployment**:
  - Namespaces
  - Deployments, Services, Ingress
- **Environment-based configuration** (`dev`, `staging`, `prod`)
- **Private Cluster Networking**
- **Production-safe deletion protection**

---

---

## ⚙️ Prerequisites

- Google Cloud Project
- **Terraform ≥ 1.3**
- **gcloud CLI**
- **kubectl CLI**
- Permissions to create:
  - GKE clusters
  - Compute networks, subnets
  - Cloud NAT
  - IAM roles

---

## 🚀 Deployment Steps

### 1️⃣ Initialize Terraform

```bash
cd gke-autopilot
terraform init -upgrade
terraform validate

terraform plan -var="environment=dev"
terraform apply -var="environment=dev"



## 📁 Repository Structure

