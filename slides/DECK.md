# Problem 1 deck — plain text source and speaker notes

The presentation itself is `Kubernetes-Security-Deck.pdf` (built from `deck.html`).
Slides 8–9 of the PDF are an appendix with the Problem 2 lab results.

Two topics chosen: **#1 Top 5 Kubernetes security attack vectors** and
**#3 Difference between Falco and KubeArmor**. Seven slides: cover, a section
and 2 content slides per topic. Speaking time about 5 minutes per topic.

---

## Slide 1 — Cover

**Kubernetes security: five attack vectors and two runtime defenders**

Problem Statement 1 · topics 1 and 3 · Top 5 Kubernetes attack vectors · Falco vs KubeArmor

> Notes: 10 minutes total: 5 on attack vectors, 5 on Falco vs KubeArmor. One
> theme throughout: attacks start at build time and end in the workload, so
> defence needs both an admission gate and a runtime sensor.

---

## Slide 2 — Section: Part 1

**Part 1 — Top 5 Kubernetes attack vectors**

Where real incidents start, and the control that stops each one

---

## Slide 3 — The five vectors

| # | Attack vector | What the attacker gets |
|---|---|---|
| 1 | Poisoned image / supply chain | Code runs with the cluster's default trust |
| 2 | Loose RBAC and stolen SA tokens | Cluster-wide API rights, often more than a user has |
| 3 | Exposed API server, kubelet, dashboard | Unauthenticated control of nodes and workloads |
| 4 | Misconfigured pod spec | `privileged`, `hostPath`, `hostNetwork`, running as root |
| 5 | Container escape and lateral move | Node access, then cloud metadata credentials |

> Notes: Vector 1: a tag, not a digest, plus no signature check. Vector 2:
> default service account tokens mounted into every pod, wildcard ClusterRoles.
> Vector 3: anonymous-auth on kubelet, dashboard without auth. Vector 4: one
> `privileged` flag removes most boundaries. Vector 5: the metadata endpoint
> hands out IAM credentials, so a pod breakout becomes a cloud breach.

---

## Slide 4 — One control per vector

**Left column: control that stops it**

- Sign images, pin digests
- Least-privilege RBAC, no auto tokens
- No public control plane
- Pod Security `restricted`
- Default-deny NetworkPolicy

**Right column: Problem 2 lab, same mindset**

- DVWA on a digest-pinned image, namespace `dvwa`
- SQL injection dumps the user table
- Command injection runs `id` in the pod
- Reflected XSS executes in the session
- A vulnerable pod needs runtime policy

> Notes: verify signatures with cosign and block `:latest` at admission; disable
> `automountServiceAccountToken`; kubelet `anonymous-auth=false` with audit logs
> shipped centrally; PSS restricted plus read-only root filesystem and no
> hostPath; NetworkPolicy default-deny and block the cloud metadata endpoint.
> Bridge to Problem 2: a pod that is allowed to run can still be abused, and that
> is the gap runtime tools watch.

---

## Slide 5 — Section: Part 2

**Part 2 — Falco vs KubeArmor**

Both watch runtime behaviour. They differ in layer, enforcement and granularity.

---

## Slide 6 — Comparison

| Dimension | Falco (CNCF) | KubeArmor (CNCF) |
|---|---|---|
| Mechanism | Syscall tracing + rules | eBPF/LSM policy engine |
| Default | Detect and alert | Block on policy |
| Granularity | Process, syscall, cluster | Per-pod file, process, net |
| Strength | Detection, forensics, SIEM | Prevention before the act |
| Risk | Alert noise | Over-blocking a workload |

> Notes: Falco answers "what happened" with rich, queryable events. KubeArmor
> answers "stop it now" with a policy attached to a pod, and it also covers VMs
> and hosts. KubeArmor policy is a Kubernetes CRD, which makes it easy to review
> in GitOps.

---

## Slide 7 — How to pick

- **Need to prove and alert on behaviour?** Falco: mature rule library, audit
  trail, easy SIEM hand-off.
- **Need to enforce least privilege inside a running pod?** KubeArmor: block
  `exec` in a web container, restrict file writes, deny outbound traffic per pod.
- **Layered answer:** Falco detects and pages, KubeArmor enforces. Run KubeArmor
  where the blast radius is worst, keep Falco for visibility.
- **Order of adoption:** admission control (Kyverno/OPA) first, then runtime
  enforcement, then detection tuning.

> Notes: close on the pattern the industry converged on: gate at admission,
> enforce at runtime, detect everywhere. AccuKnox's product follows it with
> KubeArmor-based enforcement plus cloud and Kubernetes posture. Invite the
> interviewer to pick one vector and go deep.
