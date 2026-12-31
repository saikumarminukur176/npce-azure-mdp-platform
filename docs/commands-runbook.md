# NPCE Azure Managed DevOps Pools — Complete Commands Runbook

All commands used to validate, push to GitHub, configure Azure & Azure DevOps, deploy all infrastructure, and verify the Managed DevOps Pools end-to-end.

## Configuration Variables

```bash
export SUB_ID="921c7cb7-6a8a-4d76-aea2-e6a72e5f4f98"
export SUB_NAME="Azure subscription 1"
export TENANT_ID="b447f845-919f-4ced-a0a8-df7ff3683d34"
export LOCATION="swedencentral"
export ADO_ORG="https://dev.azure.com/saikumarminukuri"
export ADO_PROJECT="BicepTeam"
export GITHUB_REPO="https://github.com/saikumarminukur176/npce-azure-mdp-platform"
export PROJECT_DIR="/Users/saikumarminukuri/Devops/projects/npce-azure-mdp-platform"
```

---

## 1. Local Validation & Git / GitHub Setup

```bash
cd "$PROJECT_DIR"

# Validate all Bicep templates
chmod +x scripts/validate.sh
./scripts/validate.sh

# Initialize local Git repository and commit
git init -b main
git add .
git commit -m "feat: initial NPCE Managed DevOps Pools Bicep platform"

# Create private GitHub repo and push
gh repo create saikumarminukur176/npce-azure-mdp-platform \
  --private \
  --source=. \
  --remote=origin \
  --push

# Subsequent commits & pushes
git add <files>
git commit -m "<message>"
git push origin main
```

*(If a bad `origin` remote was added by mistake: `git remote remove origin`)*

---

## 2. Azure CLI Login, Providers & Extensions

```bash
# Check Azure login & active subscription
az account show --query "{name:name, id:id, tenantId:tenantId}" -o json
az account set --subscription "$SUB_ID"

# Check / register required resource providers
az provider show --namespace Microsoft.DevCenter --query "registrationState" -o tsv
az provider show --namespace Microsoft.DevOpsInfrastructure --query "registrationState" -o tsv
# If not Registered:
# az provider register --namespace Microsoft.DevCenter
# az provider register --namespace Microsoft.DevOpsInfrastructure

# Install Azure DevOps CLI extension & set defaults
az extension add --name azure-devops --yes --only-show-errors
az devops configure --defaults organization="$ADO_ORG" project="$ADO_PROJECT"

# Find the Microsoft DevOpsInfrastructure service principal object ID
az ad sp list --display-name "DevOpsInfrastructure" \
  --query "[].{appId:appId, id:id, displayName:displayName}" -o json
# Returned id: 6493587e-41c8-457b-94fb-ec37d5bb0c75

# Check existing Azure resources & regions
az group list --query "[].{name:name, location:location}" -o table
az resource list --query "[].{name:name, type:type, location:location, rg:resourceGroup}" -o table
```

---

## 3. Azure DevOps Service Principal, Service Connections & Secrets

### 3.1 Create Service Principal & 5 ARM Service Connections

```bash
SP_JSON=$(az ad sp create-for-rbac \
  --name "sp-npce-mdp-bicepteam" \
  --role Contributor \
  --scopes "/subscriptions/${SUB_ID}" \
  --output json)

APP_ID=$(echo "$SP_JSON" | python3 -c "import sys, json; print(json.load(sys.stdin)['appId'])")
SP_SECRET=$(echo "$SP_JSON" | python3 -c "import sys, json; print(json.load(sys.stdin)['password'])")

export AZURE_DEVOPS_EXT_AZURE_RM_SERVICE_PRINCIPAL_KEY="$SP_SECRET"

for SC_NAME in \
  sc-npce-access-subscription \
  sc-mdp-management \
  ado-conn-sub-digitalservicep-d-npceapp-01 \
  ado-conn-sub-digitalservicep-t-npceapp-01 \
  ado-conn-sub-digitalservicep-p-npceapp-01; do
  SC_ID=$(az devops service-endpoint azurerm create \
    --org "$ADO_ORG" \
    --project "$ADO_PROJECT" \
    --name "$SC_NAME" \
    --azure-rm-service-principal-id "$APP_ID" \
    --azure-rm-subscription-id "$SUB_ID" \
    --azure-rm-subscription-name "$SUB_NAME" \
    --azure-rm-tenant-id "$TENANT_ID" \
    --query "id" -o tsv)

  az devops service-endpoint update \
    --org "$ADO_ORG" \
    --project "$ADO_PROJECT" \
    --id "$SC_ID" \
    --enable-for-all true \
    --output none
done

unset AZURE_DEVOPS_EXT_AZURE_RM_SERVICE_PRINCIPAL_KEY SP_SECRET SP_JSON
```

### 3.2 Create Variable Group with Secret SQL Passwords

```bash
gen_pw() {
  python3 -c "import secrets, string; alphabet = string.ascii_letters + string.digits + '!@#%^-_='; print('Aa1!' + ''.join(secrets.choice(alphabet) for _ in range(20)))"
}

PW_DEV=$(gen_pw)
PW_TEST=$(gen_pw)
PW_PROD=$(gen_pw)

VG_ID=$(az pipelines variable-group create \
  --org "$ADO_ORG" \
  --project "$ADO_PROJECT" \
  --name "npce-sql-secrets" \
  --authorize true \
  --description "SQL Server administrator passwords for NPCE Dev, Test, and Prod environments" \
  --variables placeholder="init" \
  --query "id" -o tsv)

az pipelines variable-group variable create --org "$ADO_ORG" --project "$ADO_PROJECT" --group-id "$VG_ID" --name "SQL_ADMIN_PASSWORD_DEV"  --value "$PW_DEV"  --secret true --output none
az pipelines variable-group variable create --org "$ADO_ORG" --project "$ADO_PROJECT" --group-id "$VG_ID" --name "SQL_ADMIN_PASSWORD_TEST" --value "$PW_TEST" --secret true --output none
az pipelines variable-group variable create --org "$ADO_ORG" --project "$ADO_PROJECT" --group-id "$VG_ID" --name "SQL_ADMIN_PASSWORD_PROD" --value "$PW_PROD" --secret true --output none
# Also add SSH public keys for the private Linux VMs in each environment:
# az pipelines variable-group variable create --org "$ADO_ORG" --project "$ADO_PROJECT" --group-id "$VG_ID" --name "VM_SSH_PUBLIC_KEY_DEV"  --value "$(cat ~/.ssh/id_ed25519.pub)" --secret true --output none
# az pipelines variable-group variable create --org "$ADO_ORG" --project "$ADO_PROJECT" --group-id "$VG_ID" --name "VM_SSH_PUBLIC_KEY_TEST" --value "$(cat ~/.ssh/id_ed25519.pub)" --secret true --output none
# az pipelines variable-group variable create --org "$ADO_ORG" --project "$ADO_PROJECT" --group-id "$VG_ID" --name "VM_SSH_PUBLIC_KEY_PROD" --value "$(cat ~/.ssh/id_ed25519.pub)" --secret true --output none
az pipelines variable-group variable delete --org "$ADO_ORG" --project "$ADO_PROJECT" --group-id "$VG_ID" --name "placeholder" --yes --output none

unset PW_DEV PW_TEST PW_PROD
```

---

## 4. Deploy Core Azure Infrastructure

```bash
# 4.1 NPCE Access Subscription (Dev Center RG + Dev Center)
az deployment sub create \
  --name deploy-npce-access \
  --location "$LOCATION" \
  --template-file "$PROJECT_DIR/infra/subscriptions/npce-access/main.bicep" \
  --parameters "$PROJECT_DIR/infra/subscriptions/npce-access/main.bicepparam" \
  --query "properties.outputs" -o json

# 4.2 Application Dev Environment
az deployment sub create \
  --name deploy-app-dev \
  --location "$LOCATION" \
  --template-file "$PROJECT_DIR/infra/subscriptions/app-dev/main.bicep" \
  --parameters "$PROJECT_DIR/infra/subscriptions/app-dev/main.bicepparam" \
  --query "properties.outputs" -o json

# 4.3 Application Test Environment
az deployment sub create \
  --name deploy-app-test \
  --location "$LOCATION" \
  --template-file "$PROJECT_DIR/infra/subscriptions/app-test/main.bicep" \
  --parameters "$PROJECT_DIR/infra/subscriptions/app-test/main.bicepparam" \
  --query "properties.outputs" -o json

# 4.4 Application Prod Environment (includes Dev Center Project & Image Gallery)
az deployment sub create \
  --name deploy-app-prod \
  --location "$LOCATION" \
  --template-file "$PROJECT_DIR/infra/subscriptions/app-prod/main.bicep" \
  --parameters "$PROJECT_DIR/infra/subscriptions/app-prod/main.bicepparam" \
  --query "properties.outputs" -o json
```

---

## 5. Assign RBAC for Managed DevOps Pool VNet Injection

`DevOpsInfrastructure` (`6493587e-41c8-457b-94fb-ec37d5bb0c75`) requires **Reader** and **Network Contributor** on each VNet (and Network Contributor on each `snet-mdp-agents` subnet).

```bash
DEVOPS_INFRA_OID="6493587e-41c8-457b-94fb-ec37d5bb0c75"

for ENV in dev test prod; do
  VNET_SCOPE="/subscriptions/${SUB_ID}/resourceGroups/rg-npce-app-network-${ENV}/providers/Microsoft.Network/virtualNetworks/vnet-npce-app-${ENV}"
  SUBNET_SCOPE="${VNET_SCOPE}/subnets/snet-mdp-agents"

  az role assignment create \
    --assignee-object-id "$DEVOPS_INFRA_OID" \
    --assignee-principal-type ServicePrincipal \
    --role "Reader" \
    --scope "$VNET_SCOPE" -o none

  az role assignment create \
    --assignee-object-id "$DEVOPS_INFRA_OID" \
    --assignee-principal-type ServicePrincipal \
    --role "Network Contributor" \
    --scope "$VNET_SCOPE" -o none

  az role assignment create \
    --assignee-object-id "$DEVOPS_INFRA_OID" \
    --assignee-principal-type ServicePrincipal \
    --role "Network Contributor" \
    --scope "$SUBNET_SCOPE" -o none
done
```

---

## 6. Check vCPU Quotas & Deploy Managed DevOps Pools

```bash
# Check available VM SKU quotas in swedencentral
az vm list-usage --location "$LOCATION" -o json | python3 -c "
import sys, json
rows = json.load(sys.stdin)
for r in rows:
    if any(k in r['name']['value'] for k in ['standardDADSv5','standardDASv5','standardDDSv5','standardDSv3','standardDSv5','standardBSFamily']):
        print(f\"{r['name']['value']}: used={r['currentValue']} limit={r['limit']}\")
"

# Deploy Dev, Test, and Prod Managed DevOps Pools
for ENV in dev test prod; do
  az deployment group create \
    --name "deploy-mdp-${ENV}" \
    --resource-group rg-npce-app-devcenter-project-prod \
    --template-file "$PROJECT_DIR/infra/subscriptions/managed-devops-pools/main.bicep" \
    --parameters "$PROJECT_DIR/infra/subscriptions/managed-devops-pools/${ENV}.bicepparam" \
    --query "properties.outputs" -o json
done
```

---

## 7. Register Azure DevOps Deployment Pipelines

After connecting GitHub once in Azure DevOps UI (`github.com_saikumarminukur176`), get its service connection ID and create all 5 deployment pipelines:

```bash
# List service connections to get GitHub connection ID
az devops service-endpoint list \
  --org "$ADO_ORG" \
  --project "$ADO_PROJECT" \
  --query "[].{id:id, name:name, type:type}" -o table

# Replace with your GitHub service connection ID
SC_ID="1aac3d03-a2d8-4911-8c99-52fecb0b082e"

az pipelines create --org "$ADO_ORG" --project "$ADO_PROJECT" --name "deploy-npce-access" --folder-path "Platform"    --repository "$GITHUB_REPO" --repository-type github --service-connection "$SC_ID" --branch main --yml-path "pipelines/azure-devops/platform/deploy-npce-access.yml" --skip-first-run true
az pipelines create --org "$ADO_ORG" --project "$ADO_PROJECT" --name "deploy-mdp-pools"   --folder-path "Platform"    --repository "$GITHUB_REPO" --repository-type github --service-connection "$SC_ID" --branch main --yml-path "pipelines/azure-devops/platform/deploy-mdp-pools.yml"   --skip-first-run true
az pipelines create --org "$ADO_ORG" --project "$ADO_PROJECT" --name "deploy-dev"         --folder-path "Application" --repository "$GITHUB_REPO" --repository-type github --service-connection "$SC_ID" --branch main --yml-path "pipelines/azure-devops/application/deploy-dev.yml"      --skip-first-run true
az pipelines create --org "$ADO_ORG" --project "$ADO_PROJECT" --name "deploy-test"        --folder-path "Application" --repository "$GITHUB_REPO" --repository-type github --service-connection "$SC_ID" --branch main --yml-path "pipelines/azure-devops/application/deploy-test.yml"     --skip-first-run true
az pipelines create --org "$ADO_ORG" --project "$ADO_PROJECT" --name "deploy-prod"        --folder-path "Application" --repository "$GITHUB_REPO" --repository-type github --service-connection "$SC_ID" --branch main --yml-path "pipelines/azure-devops/application/deploy-prod.yml"     --skip-first-run true
```

---

## 8. Verification & Monitoring Commands

```bash
# List all deployed NPCE resources
az resource list --query "[?starts_with(resourceGroup, 'rg-npce')].{rg:resourceGroup, name:name, type:type}" -o table

# List Managed DevOps agent pools in Azure DevOps
az pipelines pool list --org "$ADO_ORG" \
  --query "[?contains(name, 'mdp-npce')].{id:id, name:name, isHosted:isHosted, autoProvision:autoProvision}" -o table

# Check agent provisioning states inside each pool
for P in mdp-npce-dev mdp-npce-test mdp-npce-prod; do
  echo "=== $P ==="
  PID=$(az pipelines pool list --org "$ADO_ORG" --query "[?name=='$P'].id" -o tsv)
  az pipelines agent list --org "$ADO_ORG" --pool-id "$PID" \
    --query "[].{name:name, status:status, provisioningState:provisioningState}" -o table
done

# List pipelines and recent runs
az pipelines list --org "$ADO_ORG" --project "$ADO_PROJECT" --query "[].{id:id, name:name, path:path}" -o table
az pipelines runs list --org "$ADO_ORG" --project "$ADO_PROJECT" --top 5 \
  --query "[].{id:id, pipeline:definition.name, status:status, result:result, branch:sourceBranch}" -o table

# Inspect job timeline for a specific build run (e.g., buildId=1)
az devops invoke --org "$ADO_ORG" --area build --resource timeline \
  --route-parameters project="$ADO_PROJECT" buildId=1 \
  --query "records[?type=='Job'].{name:name, state:state, result:result, workerName:workerName}" -o table
```

---

## 9. Optional Cleanup / Teardown (Stops Ongoing Costs)

> **Warning:** This permanently deletes all deployed `rg-npce-*` resource groups.

```bash
for RG in \
  rg-npce-app-devcenter-project-prod \
  rg-npce-app-app-dev \
  rg-npce-app-app-test \
  rg-npce-app-app-prod \
  rg-npce-app-network-dev \
  rg-npce-app-network-test \
  rg-npce-app-network-prod \
  rg-npce-devcenter; do
  az group delete --name "$RG" --yes --no-wait
done
```
