# Azure Linux Web App — Terraform Infrastructure (DevSecOps)

## Overview

This project provisions **Azure Linux Web Apps** using **Terraform**, with a fully automated CI/CD pipeline built on **Azure DevOps**. It follows DevSecOps best practices by integrating **KICS** (Keeping Infrastructure as Code Secure) for static security scanning of Terraform files before any infrastructure is deployed.

The pipeline creates:
- 1 Azure Resource Group
- 2 Azure App Service Plans (Free tier, Linux)
- 2 Azure Linux Web Apps

---

## Project Structure

```
project/
├── main.tf                  # Core infrastructure resources
├── provider.tf              # Terraform provider, version, and remote backend config
├── variable.tf              # Input variable declarations
├── terraform.tfvars         # Variable values (subscription ID, names, etc.)
├── terraform.tfstate        # Terraform state file (managed remotely)
└── azure-pipelines.yml      # Azure DevOps CI/CD pipeline definition
```

---

## Infrastructure Overview

### Resources Provisioned (`main.tf`)

| Resource                   | Count | Details                                         |
|----------------------------|-------|-------------------------------------------------|
| `azurerm_resource_group`   | 1     | Named via `var.rg_name`, location: Central India |
| `azurerm_service_plan`     | 2     | `webapp123-sp-0`, `webapp123-sp-1` — Linux, F1 SKU |
| `azurerm_linux_web_app`    | 2     | `webapp-123-wa-0`, `webapp-123-wa-1`            |

> Both Web Apps depend on their respective App Service Plans using `depends_on`.

---

## Configuration

### Provider & Backend (`provider.tf`)

| Setting                | Value                    |
|------------------------|--------------------------|
| Terraform Version      | `>= 1.0.0`               |
| AzureRM Provider       | `4.66.0`                 |
| Backend Type           | Azure Blob Storage (remote state) |
| Backend Resource Group | `dev-rg`                 |
| Storage Account        | `devopssa003`            |
| Container              | `tfstate`                |
| State Key              | `prod.terraform.tfstate` |

Remote state ensures the Terraform state file is stored securely in Azure Blob Storage, enabling team collaboration and preventing state conflicts.

---

### Variables (`variable.tf` & `terraform.tfvars`)

| Variable   | Value                                  | Description                      |
|------------|----------------------------------------|----------------------------------|
| `sub_id`   | `ea95445d-a8f7-44c0-affc-843050a9e419` | Azure Subscription ID            |
| `rg_name`  | `dev-rg-appservice`                    | Resource Group name              |
| `app_name` | `webapp123-sp`                         | App Service Plan base name       |
| `web_name` | `webapp-123-wa`                        | Web App base name                |

> ⚠️ **Security Note:** The `terraform.tfvars` file contains a real Subscription ID. Do **not** commit this file to public repositories. Add it to `.gitignore` and use environment variables or Azure Key Vault in production.

---

## CI/CD Pipeline (`azure-pipelines.yml`)

### Pipeline Summary

| Setting      | Value                          |
|--------------|--------------------------------|
| Trigger      | Push to `main` branch          |
| Agent Pool   | `ubuntu-latest`                |
| Container    | `checkmarx/kics:debian`        |
| Variable Group | `variable_terraform_project1` |

### Pipeline Steps

```
1. KICS Security Scan          ← Static IaC security analysis
2. Terraform Web App Deployment ← Init → Plan → Apply
```

Both steps are defined as **reusable templates** pulled from the `template-terraform` repository in the `Azure_devops_1` Azure DevOps project.

### Template Repositories

| Repository         | Purpose                                           |
|--------------------|---------------------------------------------------|
| `template-terraform` | Shared pipeline templates for KICS scan and Terraform deployment |
| `self`             | This repository (source code being built)         |

### KICS Security Scanning

[KICS](https://kics.io/) (by Checkmarx) scans all `.tf` files for security misconfigurations, compliance issues, and infrastructure vulnerabilities **before** deployment. The pipeline runs inside the `checkmarx/kics:debian` Docker container to ensure the scan tool is always available.

---

## Getting Started

### Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) `>= 1.0.0`
- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli)
- An active Azure Subscription
- Azure Storage Account for remote state (already configured in `provider.tf`)
- Azure DevOps organization with access to the `template-terraform` repo

### Local Setup

1. **Login to Azure:**
   ```bash
   az login
   az account set --subscription "ea95445d-a8f7-44c0-affc-843050a9e419"
   ```

2. **Initialize Terraform (with remote backend):**
   ```bash
   terraform init
   ```

3. **Review the plan:**
   ```bash
   terraform plan -var-file="terraform.tfvars"
   ```

4. **Apply the infrastructure:**
   ```bash
   terraform apply -var-file="terraform.tfvars"
   ```

5. **Destroy resources when done:**
   ```bash
   terraform destroy -var-file="terraform.tfvars"
   ```

---

### Azure DevOps Pipeline Setup

1. Import this repository into your Azure DevOps project.
2. Ensure the `template-terraform` repository is available in the `Azure_devops_1` project.
3. Create a **Variable Group** named `variable_terraform_project1` in Azure DevOps Library with any sensitive values (e.g., service principal credentials).
4. Create a new pipeline pointing to `azure-pipelines.yml`.
5. Push to `main` to trigger the pipeline — KICS will scan first, then Terraform will deploy.

---

## State Management

The Terraform state is stored remotely in Azure Blob Storage:

```
Storage Account : devopssa003
Container       : tfstate
Key (file)      : prod.terraform.tfstate
```

The current state (`terraform.tfstate`) shows no active resources (`"resources": []`), indicating either a fresh environment or that resources have been destroyed.

---

## Security Considerations

| Area                  | Recommendation                                                      |
|-----------------------|---------------------------------------------------------------------|
| `terraform.tfvars`    | Add to `.gitignore`; use pipeline secret variables instead          |
| Subscription ID       | Inject via environment variable (`ARM_SUBSCRIPTION_ID`)             |
| App Service Plan SKU  | `F1` (Free) is for dev/test only; use `B1` or higher for production |
| `always_on`           | Set to `true` for production (requires paid SKU)                    |
| KICS scan             | Review and fix any flagged issues before merging to `main`          |

---

## Notes

- The `count = 2` meta-argument in `main.tf` provisions two identical App Service Plans and Web Apps using index-based naming (`-0`, `-1`).
- `always_on = false` is required for the Free (`F1`) SKU — this setting should be revisited if upgrading to a paid tier.
- The `app_name` and `web_name` variables are declared but names are currently hardcoded in `main.tf`. Consider referencing `var.app_name` and `var.web_name` for full consistency.
