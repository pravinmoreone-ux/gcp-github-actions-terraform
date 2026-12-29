# SOC 2 Type I/II & ISO 27001 Compliance Matrix

This document maps all implemented security controls to their technical configurations and auditor evidence sources.

---

## 1. CI/CD & Governance Controls

| Control | Standard Reference | Implemented In | Evidence Location |
| :--- | :--- | :--- | :--- |
| **Control A: Separation of Duties & 4-Eyes Principle** | SOC 2 CC8.1<br>ISO A.8.32 | [`.github/CODEOWNERS`](.github/CODEOWNERS:1)<br>[`.github/workflows/terraform-cd.yml`](.github/workflows/terraform-cd.yml:1) | GitHub PR review history & protected branch settings |
| **Control B: Secure Development Gates** | SOC 2 CC7.1<br>ISO A.8.25 - A.8.28 | [`.github/workflows/terraform-ci.yml`](.github/workflows/terraform-ci.yml:1) | Checkov static scan & GitHub Code Scanning alerts |
| **Control C: Audit Evidence Retention** | SOC 2 CC7.2<br>ISO A.12.4 | [`.github/workflows/terraform-ci.yml`](.github/workflows/terraform-ci.yml:68) | Downloadable 365-day SARIF & plan artifacts |
| **Control D: Zero-Secret Credential Management** | SOC 2 CC6.1<br>ISO A.8.2, A.5.17 | GCP Workload Identity Federation & Azure Federated Credentials | IAM policy bindings without static private keys |

---

## 2. Cloud Infrastructure Controls (GCP & Azure)

| Control | Standard Reference | Implemented In | Description |
| :--- | :--- | :--- | :--- |
| **Control E: Protected State Storage** | SOC 2 CC6.1<br>ISO A.8.24, A.8.13 | [`terraform/modules/gcp/compliance/main.tf`](terraform/modules/gcp/compliance/main.tf:1) | Versioned, uniform-access GCS bucket with lifecycle retention |
| **Control F: Immutable Audit Logging** | SOC 2 CC7.2<br>ISO A.8.15 | [`terraform/modules/gcp/compliance/main.tf`](terraform/modules/gcp/compliance/main.tf:23) | 365-day retention locked audit sink for `cloudaudit.googleapis.com` |
| **Control G: Preventive Guardrails** | SOC 2 CC6.1<br>ISO A.8.2 | Google Org Policy (`disableServiceAccountKeyCreation`) | Prohibits creation of long-lived service account keys |
| **Control H: Zero-Trust Network Hardening** | SOC 2 CC6.6<br>ISO A.8.20 | [`terraform/modules/gcp/network/main.tf`](terraform/modules/gcp/network/main.tf:1) | Default-deny ingress firewall, Private Google Access, VPC Flow Logs |

---

## 3. 60-Second Auditor & Interview Summary

> *"For SOC 2 and ISO 27001, we automate our controls and evidence collection directly in our IaC pipeline. Every change goes through a protected branch, CODEOWNERS peer review, automated Gitleaks secrets detection, Checkov static security analysis with SARIF output, and gated multi-environment approval. Build logs, plans, and vulnerability reports are archived as immutable audit evidence. In the cloud, state is stored in an encrypted, versioned bucket, audit logs are routed to a 365-day retention sink, and organization policy blocks static credentials, enforcing short-lived Workload Identity Federation."*
