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
     - **Network Resource Group**: Virtual Network with a `snet-private-endpoints` subnet, a `snet-mdp-agents` subnet delegated to `Microsoft.DevOpsInfrastructure/pools`, a `snet-vms` subnet for private application Virtual Machines (allowing SSH only from `snet-mdp-agents`, with `DenySshRdpInboundBaseline` at priority `4095`), NSGs, and 3 Private Endpoints with Private DNS Zones (Blob Storage, Web App, SQL Server).
     - **Application Resource Group**: Storage Account, Web App (+ App Service Plan), SQL Database (+ SQL Server) with `publicNetworkAccess: Disabled`, and a private Ubuntu 22.04 LTS Virtual Machine (no public IP, SSH key authentication, system-assigned managed identity).
   - **Application Production Subscription** additionally contains:
     - **Dev Center Project Resource Group**: Dev Center Project linked to the central Dev Center, Managed DevOps Pool management target RG, and an Azure Compute Gallery for custom agent images.

## Address Space Allocation

| Environment | VNet CIDR | Private Endpoint Subnet | MDP Delegated Subnet | VM Subnet | VM SKU |
|---|---|---|---|---|---|
| Production | `10.10.0.0/16` | `10.10.1.0/24` | `10.10.2.0/24` | `10.10.3.0/24` | `Standard_D2as_v5` |
| Test | `10.20.0.0/16` | `10.20.1.0/24` | `10.20.2.0/24` | `10.20.3.0/24` | `Standard_B2ls_v2` |
| Development | `10.30.0.0/16` | `10.30.1.0/24` | `10.30.2.0/24` | `10.30.3.0/24` | `Standard_B2als_v2` |

## Prerequisites Before Deployment

- Subscription ID is configured as `921c7cb7-6a8a-4d76-aea2-e6a72e5f4f98` and Azure DevOps organization/project as `https://dev.azure.com/saikumarminukuri` (`BicepTeam`) in the `.bicepparam` files (split subscription IDs or add more projects if needed).
- Register the `Microsoft.DevOpsInfrastructure` and `Microsoft.DevCenter` resource providers in the target subscriptions.
- Grant the `DevOpsInfrastructure` service principal `Network Contributor` on each environment's `snet-mdp-agents` subnet so VNet injection succeeds.
- Configure Azure DevOps service connections (`sc-npce-access-subscription`, `sc-mdp-management`, `ado-conn-sub-digitalservicep-d-npceapp-01`, `ado-conn-sub-digitalservicep-t-npceapp-01`, `ado-conn-sub-digitalservicep-p-npceapp-01`) and pipeline secret variables (`SQL_ADMIN_PASSWORD_DEV`, `SQL_ADMIN_PASSWORD_TEST`, `SQL_ADMIN_PASSWORD_PROD`, `VM_SSH_PUBLIC_KEY_DEV`, `VM_SSH_PUBLIC_KEY_TEST`, `VM_SSH_PUBLIC_KEY_PROD`).
