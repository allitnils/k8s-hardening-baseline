# k8s-hardening-baseline

Production-ready Kubernetes security hardening baseline aligned to the **CIS Kubernetes Benchmark v1.9** and **NIST SP 800-190**.

Covers Kyverno admission control policies, Falco runtime threat detection rules, Cilium network policies, and a GitHub Actions CI pipeline that validates every policy on every PR.

> Tested against AKS 1.29+ and vanilla Kubernetes 1.28+.

## What's included

```
policies/
  kyverno/
    pod-security/       ← block privileged containers, restrict host namespaces, require non-root
    rbac/               ← prohibit wildcard verbs, enforce least-privilege service accounts
    images/             ← require signed images, block latest tag, enforce registry allowlist
    network/            ← require NetworkPolicy on every namespace
  falco/                ← runtime threat detection rules (MITRE ATT&CK aligned)
  network/              ← Cilium CiliumNetworkPolicy manifests (default-deny + app allow rules)
scripts/
  apply.sh              ← idempotent apply script with --dry-run gate
  audit.sh              ← CIS benchmark audit against a live cluster
docs/
  CIS-BENCHMARK-MAPPING.md   ← control-by-control coverage table
  THREAT-MODEL.md            ← attack surface and mitigations
```

## CIS Benchmark coverage

| Section | Control | Implemented |
|---|---|---|
| 4.2.1 | Ensure containers do not run as root | ✅ Kyverno |
| 4.2.2 | Ensure containers are not privileged | ✅ Kyverno |
| 4.2.3 | Ensure host PID/IPC/network namespaces not shared | ✅ Kyverno |
| 4.2.4 | Ensure capabilities are dropped | ✅ Kyverno |
| 4.2.6 | Ensure container root filesystem is read-only | ✅ Kyverno |
| 4.2.8 | Ensure host ports are not used | ✅ Kyverno |
| 5.1.1 | Ensure cluster-admin role is not broadly used | ✅ Kyverno |
| 5.1.3 | Ensure wildcard verbs not used in roles | ✅ Kyverno |
| 5.1.5 | Ensure default service accounts are not bound | ✅ Kyverno |
| 5.2.1 | Ensure namespace-level NetworkPolicy exists | ✅ Kyverno + Cilium |
| 5.4.1 | Prefer Secrets over environment variables | ✅ Kyverno |
| 5.7.1 | Create admin boundaries between resources | ✅ RBAC policies |

## Prerequisites

- Kubernetes 1.28+
- [Kyverno](https://kyverno.io) ≥ 1.11 installed in the cluster
- [Falco](https://falco.org) ≥ 0.37 installed (optional but recommended)
- [Cilium](https://cilium.io) as the CNI plugin (for `CiliumNetworkPolicy` resources)

## Quickstart

### 1. Install Kyverno

```bash
helm repo add kyverno https://kyverno.github.io/kyverno/
helm install kyverno kyverno/kyverno -n kyverno --create-namespace
```

### 2. Dry-run the policies

```bash
bash scripts/apply.sh --dry-run
```

### 3. Apply

```bash
bash scripts/apply.sh
```

### 4. Audit your cluster

```bash
bash scripts/audit.sh
```

## Policy modes

Each Kyverno policy is set to `Audit` mode by default. Switch to `Enforce` when you are confident existing workloads comply:

```yaml
# In each ClusterPolicy
spec:
  validationFailureAction: Enforce   # change from Audit
```

The `apply.sh` script accepts `--enforce` to do this automatically.

## Falco rules

The `policies/falco/` directory contains custom Falco rules that extend the default ruleset:

- **Detect shell spawned in container** — catches `exec` into running pods
- **Detect write to sensitive paths** — `/etc/`, `/bin/`, `/sbin/` writes at runtime
- **Detect outbound connection to unusual ports** — flags unexpected egress
- **Detect privilege escalation** — `setuid`, `setgid`, capability manipulation

Load with:

```bash
falco -r /etc/falco/falco_rules.yaml -r policies/falco/custom_rules.yaml
```

## CI pipeline

The included GitHub Actions workflow (`.github/workflows/validate.yml`) runs on every PR:

1. Spins up a `kind` cluster
2. Installs Kyverno
3. Applies all policies in `Audit` mode
4. Runs `kyverno test` against the test manifests in `tests/`
5. Fails the PR if any policy test fails

## Licence

MIT — fork and adapt to your cluster.
