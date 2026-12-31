# NPCE Azure Managed DevOps Pools Platform

Infrastructure-as-Code (Azure Bicep) and Azure DevOps pipelines implementing the multi-subscription **NPCE Managed DevOps Pools (MDP)** reference architecture.

## Architecture Mapping

| Diagram Layer | Ownership | Repository Location |
|---|---|---|
| **NPCE Azure DevOps Organisation** (`Platform` & `Application` projects) | NPCE Managed | `pipelines/azure-devops/platform/`, `pipelines/azure-devops/application/` |
| **NPCE Access Subscription** (`Dev Center Resource Group` → `Dev Center`) | NPCE Managed | `infra/subscriptions/npce-access/` |
| **Microsoft Managed Subscription** (`Production`, `Test`, `Development` MDP Agents) | Microsoft Managed | `infra/subscriptions/managed-devops-pools/` |
| **Application Production Subscription** (Network RG, App RG, Dev Center Project RG) | Application Team Managed | `infra/subscriptions/app-prod/` |
| **Application Test Subscription** (Network RG, App RG) | Application Team Managed | `infra/subscriptions/app-test/` |
| **Application Development Subscription** (Network RG, App RG) | Application Team Managed | `infra/subscriptions/app-dev/` |

## Repository Structure

```text
npce-azure-mdp-platform/
├── docs/
│   └── architecture.md                        # Ownership, network design & deployment order
├── infra/
│   ├── modules/
│   │   ├── dev-center/main.bicep              # Central Dev Center
│   │   ├── dev-center-project/main.bicep      # Dev Center Project
│   │   ├── image-gallery/main.bicep           # Azure Compute Gallery & image definition
│   │   ├── managed-devops-pool/main.bicep     # VNet-injected Managed DevOps Pool (VMSS)
│   │   ├── network/
│   │   │   ├── vnet.bicep                     # VNet, delegated MDP subnet, PE subnet & NSGs
│   │   │   └── private-endpoint.bicep         # Reusable Private Endpoint + Private DNS Zone
│   │   └── application/
│   │       ├── storage-account.bicep          # Private Storage Account
│   │       ├── web-app.bicep                  # Private App Service Plan + Web App
│   │       ├── sql-database.bicep             # Private Azure SQL Server + Database
│   │       └── virtual-machine.bicep          # Private Ubuntu Linux VM (SSH key auth)
│   └── subscriptions/
│       ├── npce-access/                       # Subscription-scope: Dev Center RG & Dev Center
│       ├── app-prod/                          # Subscription-scope: Network, App & Dev Center Project RGs
│       ├── app-test/                          # Subscription-scope: Network & App RGs
│       ├── app-dev/                           # Subscription-scope: Network & App RGs
│       └── managed-devops-pools/              # Prod, Test & Dev MDP pool agent configs
├── pipelines/
│   ├── templates/bicep-validate-deploy.yml    # Shared lint, what-if & deploy template
│   └── azure-devops/
│       ├── platform/                          # Pipelines for NPCE Platform project
│       └── application/                       # Pipelines for Application project
└── scripts/
    └── validate.sh                            # Local Bicep syntax & structure validation
```

## Deployment Order

See [docs/architecture.md](docs/architecture.md) for full details and prerequisites.

1. **NPCE Access Subscription** (`infra/subscriptions/npce-access/`) — deploys `rg-npce-devcenter` and the central Dev Center.
2. **Application Subscriptions** (`app-prod`, `app-test`, `app-dev`) — deploys Network RGs (VNets + delegated MDP subnets + Private Endpoints; plus `snet-vms` in `app-dev`), Application RGs (Storage, Web App, SQL Database; plus a private Ubuntu Linux VM in `app-dev`), and in `app-prod` the Dev Center Project RG (Dev Center Project + Azure Image Gallery).
3. **Managed DevOps Pools** (`infra/subscriptions/managed-devops-pools/`) — deploys `mdp-npce-prod`, `mdp-npce-test`, and `mdp-npce-dev` injected into each environment's `snet-mdp-agents` subnet.

## Local Validation

```bash
chmod +x scripts/validate.sh
./scripts/validate.sh
```
