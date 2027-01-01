# Multi-Cloud IaC CI/CD Architecture & Study Guide (2-Repo Model)

This guide documents the **2-Repo Enterprise CI/CD & Compliance Architecture** implemented across `gcp-github-actions-terraform` (Infra Repo) and `central-compliance-pipeline` (Platform/Security Repo), including the architectural theory, pipeline flows, annotated code, implementation steps, and interview talking points.

---

## 1. Architecture Theory & Design Rationale

### Why the 2-Repo Model?
In production DevSecOps, storing infrastructure code and security/pipeline definitions in a single unprotected repository allows any developer who can merge code to weaken security checks (for example, adding `|| true` or `--soft-fail` to Checkov) or alter deployment logic.

The **2-Repo Model** separates **what is deployed** from **how it is validated and deployed**:

| Repository | Owner | Responsibility |
| :--- | :--- | :--- |
| **1. `gcp-github-actions-terraform`** *(Infra Repo)* | Cloud / App Engineers | Terraform root modules (`terraform/gcp`, `terraform/azure`), reusable infra modules (`terraform/modules/`), environment `.tfvars` / `backend.tfvars`, and thin caller workflows. |
| **2. `central-compliance-pipeline`** *(Central Platform & SecOps Repo)* | Security / Platform Team | Centralized reusable workflows (`workflow_call`): mandatory security gates (Gitleaks, Checkov SARIF, `fmt`/`validate`) and standardized CD deployment logic. |

### Five Core Security & Reliability Principles

1. **Keyless Authentication via OIDC (`id-token: write`)**
   - **What:** GitHub Actions mints a short-lived OpenID Connect (OIDC) JWT per job and exchanges it with GCP Workload Identity Federation (WIF) or Azure Entra ID.
   - **Why:** Eliminates long-lived static JSON service account keys or client secrets in GitHub Secrets. Tokens expire automatically and are bound to repository, branch, and environment claims.
2. **Environment-Scoped OIDC Trust (`environment:prod`)**
   - **What:** When a job specifies `environment: prod`, GitHub sets the OIDC `sub` claim to `repo:<org>/<repo>:environment:prod`.
   - **Why:** If GCP/Azure trusts only that `sub` claim for production, a `dev` job or feature branch **cannot** impersonate production credentials—even if someone triggers a workflow elsewhere.
3. **Separation of Duties (`CODEOWNERS` + GitHub Environments)**
   - **What:** `.github/CODEOWNERS` enforces mandatory review on `/terraform/` and `/.github/workflows/`. GitHub Environments (`stage`, `prod`) enforce manual reviewer approvals with **Prevent self-review** enabled.
   - **Why:** Satisfies SOC 2 Type II (`CC8.1`) and ISO 27001 (`A.8.32`) change-authorization controls: the author cannot self-approve production changes or bypass the central caller.
4. **Concurrency Control (`cancel-in-progress: false`)**
   - **What:** Locks deployments per branch (`group: terraform-cd-${{ github.ref }}`) without cancelling an active run.
   - **Why:** Prevents two parallel `terraform apply` runs from corrupting remote state or failing on state locks, and never kills an in-flight infrastructure change mid-apply.
5. **Immutable Plan-then-Apply (`plan -out=tfplan` → `apply tfplan`)**
   - **What:** Generates a binary plan file and applies that exact plan.
   - **Why:** Guarantees what was computed and checked is identical to what gets provisioned.

---

## 2. End-to-End Pipeline Flows

### A. CI Flow (Pull Request & Push Security Gate)

```mermaid
flowchart LR
    Dev[Developer opens PR<br/>to main] --> CI[.github/workflows/terraform-ci.yml<br/>Thin Caller]
    CI -->|workflow_call| Gate[central-compliance-pipeline<br/>reusable-compliance-gate.yml]
    Gate --> S1[1. Gitleaks<br/>Secret Scan]
    Gate --> S2[2. terraform fmt -check<br/>& terraform validate]
    Gate --> S3[3. Checkov IaC Scan<br/>Strict Mode + SARIF]
    S3 -->|if: always| Sec[Upload SARIF to<br/>GitHub Code Scanning]
    S3 -->|if: always| Ev[Archive Audit Evidence<br/>365-day Retention]
    S1 & S2 & S3 -->|All Pass + CODEOWNERS| Merge[Allowed to Merge to main]
```

### B. CD Flow (Multi-Environment Promotion: `dev` → `stage` → `prod`)

```mermaid
flowchart TD
    T1[Push to main<br/>terraform/gcp/** or modules/**] --> DEV
    T2[Manual workflow_dispatch<br/>target_env: dev / stage / prod] -->|target_env == dev| DEV
    T2 -->|target_env == stage| STAGE
    T2 -->|target_env == prod| PROD

    subgraph Central["central-compliance-pipeline/reusable-terraform-cd.yml"]
        direction TB
        C1[Checkout + OIDC Auth] --> C2[terraform init -backend-config]
        C2 --> C3[terraform plan -out=tfplan]
        C3 --> C4[terraform apply tfplan]
    end

    DEV["1. Deploy -> DEV<br/>(environment: dev · Auto)"] -->|success| STAGE["2. Deploy -> STAGE<br/>(environment: stage · ⏸ Reviewer Gate)"]
    STAGE -->|success| PROD["3. Deploy -> PROD<br/>(environment: prod · ⏸ Reviewer Gate + No Self-Review)"]
```

---

## 3. Code & Component Walkthrough

### Repo 1: `gcp-github-actions-terraform` (Infra Repo)

1. **CI Caller — `.github/workflows/terraform-ci.yml`**
   - Triggers on `pull_request` and `push` to `main` for `terraform/**`, plus `workflow_dispatch`.
   - Grants `security-events: write` (for SARIF upload) and `pull-requests: write` (for PR status).
   - Calls `pravinmoreone-ux/central-compliance-pipeline/.github/workflows/reusable-compliance-gate.yml@main` with `working-directory: "terraform/gcp"` and `terraform-version: "1.9.0"`.

2. **CD Caller — `.github/workflows/terraform-cd.yml`**
   - Triggers on `push` to `main` (when `terraform/gcp/**`, `terraform/modules/**`, or `terraform-cd.yml` changes) or manual `workflow_dispatch` with `target_env` (`dev`, `stage`, `prod`).
   - Uses `concurrency` (`cancel-in-progress: false`) to protect Terraform state.
   - Defines three jobs (`deploy-dev`, `deploy-stage`, `deploy-prod`) that each call `reusable-terraform-cd.yml@main` with `secrets: inherit`.
   - `deploy-stage` and `deploy-prod` use `if: always() && (needs.<prev>.result == 'success' || github.event.inputs.target_env == '<env>')` so manual promotion to `stage` or `prod` works even when upstream jobs are skipped.

3. **Azure CI/CD — `.github/workflows/terraform-azure.yml`**
   - Runs `validate` (`fmt`, `validate`, Checkov) → `plan` (uploads `azure-tfplan` artifact) → `apply` (on `main` using `azure/login@v2` with `ARM_USE_OIDC: "true"`).

4. **Governance — `.github/CODEOWNERS`**
   ```text
   * @pravinmoreone-ux
   /terraform/ @pravinmoreone-ux
   /.github/workflows/ @pravinmoreone-ux
   ```
   Protects both infrastructure code and the thin workflow callers from unauthorized edits.

### Repo 2: `central-compliance-pipeline` (Central Platform/SecOps Repo)

1. **Reusable Compliance Gate — `.github/workflows/reusable-compliance-gate.yml`**
   - Triggered via `on: workflow_call`.
   - Runs Gitleaks secret detection, `terraform fmt -check`, `terraform validate`, and Checkov IaC scanning (`-o sarif`).
   - Uses `if: always()` on `github/codeql-action/upload-sarif@v3` and `actions/upload-artifact@v4` (365-day retention) so security findings and audit artifacts are always captured even when Checkov blocks a PR.

2. **Reusable CD Workflow — `.github/workflows/reusable-terraform-cd.yml`**
   - Accepts `inputs` (`environment`, `working-directory`, `terraform-version`) and `secrets` (`GCP_WORKLOAD_IDENTITY_PROVIDER`, `GCP_SERVICE_ACCOUNT`).
   - Sets `environment: ${{ inputs.environment }}` on the `deploy` job so the **caller repo's** GitHub Environment approval rules and OIDC subject claim (`environment:<env>`) are enforced.
   - Executes `checkout` → `google-github-actions/auth@v2` (OIDC) → `setup-terraform` → `terraform init -backend-config=environments/<env>/backend.tfvars` → `terraform plan -var-file=environments/<env>/terraform.tfvars -out=tfplan` → `terraform apply tfplan`.

---

## 4. Step-by-Step Implementation Runbook

### Step 1: Configure Central Repo (`central-compliance-pipeline`)
1. Ensure `.github/workflows/reusable-compliance-gate.yml` and `.github/workflows/reusable-terraform-cd.yml` exist on `main`.
2. Protect `main` in `central-compliance-pipeline` so only Security/Platform maintainers can modify reusable workflows.
3. *(Production hardening)* Pin caller `uses:` references to immutable commit SHAs or release tags (e.g., `@v1.0.0`) instead of `@main`.

### Step 2: Configure GitHub Environments (`gcp-github-actions-terraform`)
Go to **Settings → Environments** and create:
- **`dev`**: No required reviewers (auto-deploys on merge); Deployment branches = `Selected branches` → `main`.
- **`stage`**: **Required reviewers** enabled (1+ reviewer); Deployment branches = `main`.
- **`prod`**: **Required reviewers** enabled (1–2 reviewers) + **Prevent self-review** checked; Deployment branches = `main`.

### Step 3: Configure OIDC & Secrets
In **Settings → Secrets and variables → Actions**, configure:
- `GCP_WORKLOAD_IDENTITY_PROVIDER` (full WIF provider resource name)
- `GCP_SERVICE_ACCOUNT` (Terraform deployer service account email)
- *(For Azure)* `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`

### Step 4: Configure Branch Protection on `main`
Go to **Settings → Branches → Branch protection rules** for `main`:
- Require a pull request before merging + Require approval from **Code Owners**.
- Require status checks to pass: select **Central Compliance Gate**.

### Step 5: Test End-to-End
1. **CI Test:** Open a PR modifying `terraform/gcp/` → verify **Central Compliance Gate** runs Gitleaks + Checkov, posts SARIF alerts under **Security → Code scanning**, and blocks merge on violations.
2. **CD Test:** Merge to `main` (or run **Actions → IaC Multi-Environment CD Pipeline → Run workflow**) → verify `DEV` deploys automatically, `STAGE` pauses in **Waiting** until approved, and `PROD` pauses until approved by a different reviewer.

---

## 5. Compliance Mapping & Interview Prep

| Control Area | Implementation | SOC 2 / ISO 27001 Mapping |
| :--- | :--- | :--- |
| **Change Authorization** | `CODEOWNERS` + `stage`/`prod` Environment approvals + Prevent self-review | SOC 2 CC8.1 / ISO A.8.32 |
| **Shift-Left Security** | Central `reusable-compliance-gate.yml` (Gitleaks + strict Checkov) | SOC 2 CC7.1 / ISO A.8.25–A.8.28 |
| **Credential Management** | Keyless OIDC (`google-github-actions/auth@v2`, `azure/login@v2`) | SOC 2 CC6.1 / ISO A.8.2 |
| **Audit Evidence** | 365-day SARIF/scan artifacts + GitHub approval logs + GCP audit sink | SOC 2 CC7.2 / ISO A.8.15 |

### 60-Second Interview Summary
> *"We use a 2-repo DevSecOps architecture. Application and infrastructure engineers work in the Terraform repo, which only contains module code, environment tfvars, and thin caller workflows protected by `CODEOWNERS` and branch protection. All security gates—Gitleaks, strict Checkov with SARIF upload, and 365-day audit evidence—plus the standardized `init → plan → apply` CD logic live in a separate central repository owned by Platform/Security and invoked via `workflow_call`. On merge to `main`, `dev` auto-deploys, while `stage` and `prod` pause at GitHub Environment gates with required reviewers and self-approval disabled. Authentication is 100% keyless using OIDC scoped to `environment:prod`, so no static cloud keys exist and non-prod jobs cannot access prod credentials."*
