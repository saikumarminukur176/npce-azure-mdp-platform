# NP Baseline Implementation Guide & Real-Time Examples

This guide maps the **NP Developer Guide (v1.4, Issue Date: 24/12/2026)** baseline requirements directly onto this repository (`npce-azure-mdp-platform`) and walks through **6 real-time day-to-day scenarios** with explanations.

---

## 1. Baseline Requirements Mapping

| NP Guide Section | Requirement | Implementation in This Repo |
|---|---|---|
| **2.1 AVD** | Pooled (browser-only, QR watermark, screenshots allowed) vs Personal (VS Code/Git/`kubectl`, one-way clipboard, required for Bastion). `digitalservice` staff need VPN profile `DR2`. | Documented in Scenario 1 & 3 below. |
| **2.2 Dev Box (SDE)** | Project config (`allowedSkus`, `allowedImages`, `maxDevBoxesPerUser`, `adoGit` catalog on `main` at `imageDefinitions`). Use `userTasks:` for elevated installs. Reboot after first login. LAPS `devboxadmin` for updates. | [imageDefinitions/imagedefinition.yaml](../imageDefinitions/imagedefinition.yaml) & [imageDefinitions/devbox-project-config.example.json](../imageDefinitions/devbox-project-config.example.json) |
| **3 & 4 Bastion + JIT** | Control plane = AVD/SDE. Data plane = Secure Admin Platform VM via Bastion. Personal AVD only + 2 PIM roles (`Bastion Reader`, `Cloud Operator`) + JIT (`10.5.3.0/26` UKS / `10.105.3.0/26` UKW) above priority `4095`. | [infra/modules/network/vnet.bicep](../infra/modules/network/vnet.bicep) (`DenySshRdpInboundBaseline` at priority `4095` + `avdBastionSourceCidr`) |
| **5.1 & 5.2 ADO Pipelines** | Org: `https://dev.azure.com/digitalservicePlatform`. HTTPS + OAuth clone. SC naming: `ado-conn-sub-digitalservicep-<env>-<service>-01` (`d`/`t`/`s`/`p`). First run needs `pipelineapprovers` PIM + **Re-evaluate permissions**. | [deploy-dev.yml](../pipelines/azure-devops/application/deploy-dev.yml), [deploy-test.yml](../pipelines/azure-devops/application/deploy-test.yml), [deploy-prod.yml](../pipelines/azure-devops/application/deploy-prod.yml) |
| **5.3 Azure Artifacts** | Project-scoped package feeds (NuGet, npm, Python, Maven, Universal). Build Service gets `Feed Publisher (Contributor)`. ACR for containers. | Scenario 5 below. |
| **6 Azure Policy** | Enforced naming and tagging (including `serviceName` tag matching SC). Support ticket for exemptions. | `serviceName` & `ComplianceBaseline` tags in `app-dev`, `app-test`, `app-prod` `main.bicep` |
| **7 PIM** | JIT/JEA via Azure Resources (`Cloud Operator`, `Bastion Reader`) and Groups (`Contributor`, `RelAdmin`, `BuildAdmin`, `pipelineapprovers`). Code-first outside `dev`. | Scenarios 3 & 4 below. |
| **8 Entra** | Shared resource; no direct customer access. Raise a ticket for SPNs, Managed Identities, Enterprise Apps. | Scenario 6 below. |
| **9 Transferring Files** | Pull code via Git Remotes; no external deployments into NP. Non-code files via MS Teams web inside AVD/Dev Box. | Scenario 5 below. |

---

## 2. Real-Time Examples with Explanations

### Scenario 1: First-Day Login (Choosing Pooled AVD vs Personal AVD vs Dev Box)

**Situation:** You join a project as a `digitalservice` DevOps engineer and need to check a failed Azure DevOps pipeline, share your screen with a teammate, and later SSH/RDP into a private VM via Bastion.

- **Step 1 (VPN):** Request your VPN profile be switched to **`DR2`** (Section 2.4).
- **Step 2 (Choose the right desktop in Windows App):**
  - Need to **screenshare a failing ADO pipeline** on a call? Open the **Pooled AVD host** (identifiable by the **QR code watermark**). Screenshots/screenshare work, but only Edge + Azure Storage Explorer are installed, there is **no shared clipboard**, and saved files vanish on logout.
  - Need to **edit Bicep/YAML in VS Code, run `git`/`kubectl`, or open Azure Bastion**? Open the **Personal AVD host**. You get **one-way clipboard** (copy from laptop → paste into AVD, never AVD → laptop to prevent data exfiltration).
  - Need a **customizable Windows 11 developer workstation** (e.g. with OpenSSL, Bicep CLI, custom SDKs)? Request a **Dev Box (SDE)** built from `imageDefinitions/imagedefinition.yaml`.

> **Why this matters:** Pooled hosts protect data with non-persistence and no clipboard; Personal hosts allow Bastion/data-plane workflows while blocking screen capture to prevent policing data leakage.

---

### Scenario 2: Adding a New Tool (OpenSSL) to Every Engineer's Dev Box

**Situation:** Your team needs **OpenSSL** on Dev Boxes. You do **not** have local admin rights.

1. Edit [imageDefinitions/imagedefinition.yaml](../imageDefinitions/imagedefinition.yaml) on a feature branch and add the `~/winget` entry under **`userTasks:`** (not as a manual post-login installer).
2. Raise a PR and **merge to `main`** in `https://dev.azure.com/PDSPlatform/<Project Name>/_git/DevCenter`.
   - NP's `adoGit` catalog **only picks up changes from `main`**.
   - Auto-sync runs every **30 minutes** (or trigger a manual sync in **Azure DevCenter → Project Catalog blade**).
3. Create a new Dev Box from `pool01` (`general_i_8c_32gb256ssd_v2` = 8 vCPU, 32 GB RAM, 256 GB SSD).
4. After first login, **reboot once** so `userTasks:` finish cleanly.
5. **Later, if an app prompts for admin to update:** Request the time-limited, device-specific **LAPS password** for `devboxadmin` from the NP core team.

> **Why this matters:** Existing running Dev Boxes stay untouched when you update the image definition, letting teams roll out new tools safely with zero admin password sprawl.

---

### Scenario 3: Accessing a Private VM or SQL Database (Data Plane) via Bastion + JIT

**Situation:** Production SQL (`sqldb-npce-app-prod`) has `publicNetworkAccess: Disabled`, and the Linux/SAP VM (`vm-npce-app-prod`) has **no public IP** and our `DenySshRdpInboundBaseline` NSG rule at priority `4095`.

1. Log into your **Personal AVD host** (Pooled AVD and Dev Box will **not** work for Bastion).
2. Open **Azure Portal → Privileged Identity Management → My Roles → Azure resources** and activate **both** roles:
   - `Bastion Reader` on `rg-digitalservicep-uks-p-bas-001`
   - `Cloud Operator` on `sub-digitalservicep-p-npceapp-01` (replace with your target subscription)
3. Open the VM → **Connect → Manage JIT → Request access**:
   - **Toggle:** `On`
   - **Allowed source IP:** `IP range`
   - **IP range:** `10.5.3.0/26` (UK South AVD) or `10.105.3.0/26` (UK West AVD)
   - **Time range:** `1` hour (least privilege)
   - **Justification:** `"Investigating INC-10421 SQL connectivity timeout"`
   - Click **Open ports**.
4. Verify in **Networking → Inbound port rules** that the Defender for Cloud JIT rule appears **above** priority `4095` (`DenySshRdpInboundBaseline`).
5. Go to **Bastion**, select **RDP** (port `3389` for Secure Admin Platform VM / SSMS) or **SSH** (port `22` for Linux VM), set **Authentication Type: Microsoft Entra ID**, and connect. A new browser tab opens directly to the VM.

> **Why this matters:** Combining PIM + JIT + Entra ID Bastion ensures zero standing network exposure and a full audit trail for every data-plane session.

---

### Scenario 4: First-Time Deployment of `deploy-prod.yml` in Azure DevOps

**Situation:** You merge a Bicep change to `main` and trigger [deploy-prod.yml](../pipelines/azure-devops/application/deploy-prod.yml), which references `ado-conn-sub-digitalservicep-p-npceapp-01`. ADO pauses and says **"This pipeline needs permission to access a resource (service connection / variable group) before this run can continue."**

1. Check the service connection name matches the subscription's `serviceName` tag (`npceapp`):
   - Dev: `ado-conn-sub-digitalservicep-d-npceapp-01`
   - Test: `ado-conn-sub-digitalservicep-t-npceapp-01`
   - Prod: `ado-conn-sub-digitalservicep-p-npceapp-01`
   - Attempting to deploy to Prod using the `t` (Test) service connection will be **denied by scope**.
2. In Azure Portal → **PIM → Groups**, activate:
   - Your ADO role group (e.g. `Contributor`, `RelAdmin`, or `BuildAdmin`), **AND**
   - The group ending in **`pipelineapprovers`**.
3. If ADO was already open in your browser, click the **person-with-cog icon (top right) → Permissions → Re-evaluate permissions**.
   - Without this click, ADO group changes can take up to **1 hour** to reflect!
4. Return to the waiting pipeline run and click **Permit / Approve**. The Managed DevOps Pool agent (`mdp-npce-prod`) executes `az deployment sub what-if` followed by `az deployment sub create`.

---

### Scenario 5: Importing Code from GitHub & Moving Non-Code Files Safely

**Situation:** You prototyped a microservice outside NP in GitHub (or another ADO org) and need to deploy it into NP, plus bring over an architecture diagram PDF.

- **Code (YES — Git Remotes over HTTPS + OAuth):**
  ```bash
  # Run inside Personal AVD or Dev Box (HTTPS only, NOT SSH)
  git clone https://dev.azure.com/digitalservicePlatform/<Project>/_git/<Repo>
  cd <Repo>
  git remote add upstream https://github.com/<org>/<external-repo>.git
  git fetch upstream
  git merge upstream/main --allow-unrelated-histories
  git push origin main
  ```
  Now trigger the NP ADO pipeline inside `digitalservicePlatform`.
- **Direct deployment from external GitHub Actions / external ADO org (NO):** Prohibited by NP security baseline (Section 9).
- **Packages (npm/NuGet/Python/Maven):** Publish to the project-scoped **Azure Artifacts** feed (Build Service already holds `Feed Publisher (Contributor)`). Push container images to your subscription's **ACR**.
- **Non-code files (PDFs, diagrams, Word docs):** Open the **web version of MS Teams** inside AVD/Dev Box, sign in with your corporate credentials, and download/upload the file (subject to your org's conditional access).

---

### Scenario 6: Azure Policy Blocks & Entra Requests

**Situation A — Policy Block on Deployment:** Your pipeline fails with `RequestDisallowedByPolicy` because a resource group is missing the `serviceName` tag or violates the NP naming convention (`MCAF Enterprise Scale Landing Zone`).

- **Fix:** Add the required `serviceName` tag (already parameterized in `infra/subscriptions/app-{dev,test,prod}/main.bicep`) and re-run via ADO pipeline — **do not** manually patch resources in the Portal outside `dev` (code-first principle, Section 7).
- **If a genuine exception is needed:** Raise a support ticket requesting either compliance guidance or a **time-bound / permanent exemption** (subject to cyber security review).

**Situation B — Need a Managed Identity or Service Principal:**

- You cannot create or edit Entra ID objects directly because **Entra is a shared resource across all NP customers** (Section 8).
- Raise a support ticket including:
  - Target subscription (`sub-digitalservicep-p-npceapp-01`)
  - Identity type (`User-Assigned Managed Identity`, `Service Principal`, or `Enterprise App`)
  - Required RBAC roles & scope (e.g. `Key Vault Secrets User` on `kv-npce-app-prod`)
  - Justification / owning team.

---

## 3. Dev Box Tooling Classification & Licensing Matrix

To keep [imagedefinition.yaml](../imageDefinitions/imagedefinition.yaml) clean and compliant with **NP Developer Guide v1.4 (Sections 2.2, 2.3 & 9)**, your requested tools are split into three categories:

| Category | Tools | How They Are Handled |
|---|---|---|
| **Installed on Dev Box (`userTasks:`)** | Azure CLI, Azure Storage Explorer, Bicep CLI, Git Desktop (GitHub Desktop), `kubectl`, `kubelogin`, Helm, PowerShell 7, VS Code, ArgoCD CLI, Python 3, OpenSSL, PostgreSQL client (`psql`), WSL 2 (`build-essential` inside Ubuntu) | Active in `imagedefinition.yaml` via `~/winget` and `~/powershell` (merged to `main`). Reboot after first login so `userTasks` and WSL 2 finish cleanly. |
| **Azure Enterprise Cloud Services** *(not desktop installs)* | AKS, Azure Database for PostgreSQL (Flexible Server), Azure Managed Redis / Redis Cache, Azure Key Vault Premium, Azure Managed HSM, Azure Monitor, Microsoft Defender for Cloud, Azure Repos | Provisioned in Azure subscriptions via Bicep/ADO pipelines. Dev Box installs the matching CLI extensions (`azure-devops`, `rdbms-connect`, `redisenterprise`, `security`) and built-in `az` groups (`aks`, `keyvault`, `monitor`, `redis`). |
| **Third-Party (Separate Licensing & Risk Review)** | **SonarQube Community**, **Elasticsearch**, **Kibana**, **Claude Code** | **Commented out / gated** in `imagedefinition.yaml`. Not included in Azure Enterprise subscriptions; require separate licensing + sign-off from your digitalservice Secure Systems Development Team risk specialist. (Elasticsearch & Kibana are server workloads best deployed in private AKS/ACR; Claude Code requires explicit NP data-egress approval.) |

> **Duplicate note:** Your input listed PostgreSQL / Redis / Key Vault Premium / Managed HSM / Azure Monitor / Defender for Cloud twice (once as platform names and once by product tier); each is mapped once in the YAML and table above for clarity.

