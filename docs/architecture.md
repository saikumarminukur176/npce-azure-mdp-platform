# Architecture Overview

## Ownership Boundaries

1. **Microsoft Managed (`Microsoft Managed Subscription`)**
   - Hosts the compute backing the **Production**, **Test**, and **Development** Managed DevOps Pool agents.
   - Each pool injects its agent NIC into the corresponding environment's delegated subnet (`snet-mdp-agents`).
2. **NPCE Managed (`NPCE Access Subscription` & `Azure DevOps Organisation`)**
   - Hosts the Azure DevOps organisation with **Platform** and **Application** projects.
   - Hosts the central **Dev Center** (`dc-npce-platform`) in `rg-npce-devcenter`.
3. **Application Team Managed (`Application Production / Test / Development Subscriptions`)**
   - Each subscription contains:
     - **Network Resource Group**: Virtual Network with a `snet-private-endpoints` subnet, a `snet-mdp-agents` subnet delegated to `Microsoft.DevOpsInfrastructure/pools`, NSGs, and 3 Private Endpoints with Private DNS Zones (Blob Storage, Web App, SQL Server).
     - **Application Resource Group**: Storage Account, Web App (+ App Service Plan), and SQL Database (+ SQL Server) with `publicNetworkAccess: Disabled`.
   - **Application Production Subscription** additionally contains:
     - **Dev Center Project Resource Group**: Dev Center Project linked to the central Dev Center, Managed DevOps Pool management target RG, and an Azure Compute Gallery for custom agent images.

## Address Space Allocation

| Environment | VNet CIDR | Private Endpoint Subnet | MDP Delegated Subnet |
|---|---|---|---|
| Production | `10.10.0.0/16` | `10.10.1.0/24` | `10.10.2.0/24` |
| Test | `10.20.0.0/16` | `10.20.1.0/24` | `10.20.2.0/24` |
| Development | `10.30.0.0/16` | `10.30.1.0/24` | `10.30.2.0/24` |

## Prerequisites Before Deployment

- Subscription ID is configured as `921c7cb7-6a8a-4d76-aea2-e6a72e5f4f98` and Azure DevOps organization/project as `https://dev.azure.com/saikumarminukuri` (`BicepTeam`) in the `.bicepparam` files (split subscription IDs or add more projects if needed).
- Register the `Microsoft.DevOpsInfrastructure` and `Microsoft.DevCenter` resource providers in the target subscriptions.
- Grant the `DevOpsInfrastructure` service principal `Network Contributor` on each environment's `snet-mdp-agents` subnet so VNet injection succeeds.
- Configure Azure DevOps service connections (`sc-npce-access-subscription`, `sc-mdp-management`, `sc-app-dev-subscription`, `sc-app-test-subscription`, `sc-app-prod-subscription`) and pipeline secret variables (`SQL_ADMIN_PASSWORD_DEV`, `SQL_ADMIN_PASSWORD_TEST`, `SQL_ADMIN_PASSWORD_PROD`).
