# AccuKnox — Solution Engineer Trainee submission

Two deliverables for the two problems in the brief.

| Problem | Deliverable | Where |
|---|---|---|
| 1. Pick 2 of 5 topics, 2–5 slides each | Deck: **Top 5 Kubernetes security attack vectors** + **Falco vs KubeArmor** | `slides/DECK.md` (+ deck artifact) |
| 2. Local k8s cluster + DVWA + 3 attack surfaces | kind cluster, manifests, automated attack demo | `cluster/`, `k8s/`, `demo/` |

Problem 1 topics chosen: **#1 Top 5 Kubernetes security attack vectors** and **#3 Difference between Falco and KubeArmor**. Falco vs KubeArmor is the runtime-defence pair that AccuKnox works in, and it ties directly into Problem 2: a vulnerable workload needs runtime policy, not only a hardened cluster.

---

## Problem 2 — DVWA on a local Kubernetes cluster

### What runs

```
kind cluster "dvwa-lab" (1 control-plane node, v1.37.0, Docker provider)
└── namespace dvwa
    ├── Deployment dvwa-db   mariadb:10.11   ClusterIP  dvwa-db:3306   + PVC 1Gi
    └── Deployment dvwa      ghcr.io/digininja/dvwa:latest
                             NodePort 30080 -> pod :80
                             initContainer waits for dvwa-db:3306
```

The DVWA image and its environment variables are the official ones from the DVWA
`compose.yml` (`DB_SERVER`, `DB_DATABASE`, `DB_USER`, `DB_PASSWORD`), translated to
Kubernetes objects. `DEFAULT_SECURITY_LEVEL=low` makes the demo payloads work on
first login.

### Prerequisites

Docker (running), `kind`, `kubectl`, `curl`. On macOS: `brew install kind`.

### Run it

```bash
./cluster/up.sh          # create cluster, apply manifests, wait, initialise DB
open http://127.0.0.1:30080     # login admin / password
./demo/attacks.sh        # run all three attacks from the terminal
./cluster/down.sh        # delete the lab cluster
```

![DVWA login page served from the dvwa pod](slides/dvwa-login.png)

`up.sh` never touches another cluster: every command is
`kubectl --context kind-dvwa-lab`. The default kubeconfig context on this machine
points at an AWS EKS cluster, so the explicit context is deliberate.

### Sample k8s setup (captured output)

```
$ kubectl --context kind-dvwa-lab get nodes
NAME                     STATUS   ROLES           AGE   VERSION
dvwa-lab-control-plane   Ready    control-plane   23s   v1.37.0

$ kubectl --context kind-dvwa-lab get all -n dvwa
NAME                           READY   STATUS    RESTARTS   AGE
pod/dvwa-564dd5f759-dl8gd      1/1     Running   0          2m22s
pod/dvwa-db-65f95f5869-dtjcn   1/1     Running   0          2m22s

NAME              TYPE        CLUSTER-IP    EXTERNAL-IP   PORT(S)        AGE
service/dvwa      NodePort    10.96.92.11   <none>        80:30080/TCP   2m22s
service/dvwa-db   ClusterIP   10.96.41.42   <none>        3306/TCP       2m22s

NAME                      READY   UP-TO-DATE   AVAILABLE   AGE    IMAGES
deployment.apps/dvwa      1/1     1            1           2m22s  ghcr.io/digininja/dvwa:latest
deployment.apps/dvwa-db   1/1     1            1           2m22s  docker.io/library/mariadb:10.11
```

### The three attack surfaces

DVWA documents these under "Injection Attacks" and "Cross-Site Scripting". All
three are run automatically by `demo/attacks.sh` (login, force security level
`low`, send the payload, print the evidence) and are also clickable in the browser.

**1. SQL Injection — one input field dumps the whole user table**

```
payload: 1' UNION SELECT user, password FROM users #
server query: SELECT first_name, last_name FROM users WHERE user_id = '$id'

First name: admin
Surname: admin
First name: admin
Surname: 5f4dcc3b5aa765d61d8327deb882cf99      <- MD5 of "password"
First name: gordonb
Surname: e99a18c428cb38d5f260853678922e03
First name: 1337
Surname: 8d3533d75ae2c3966d7e0d4fcc69216b
```

The input is concatenated into SQL with no parameterisation, so `UNION SELECT`
replaces the intended row set with credentials. Fix: prepared statements, and a
least-privilege DB user.

**2. Command Injection — code execution inside the pod**

```
payload: 127.0.0.1; id; uname -a      (module runs: ping -c 4 $target)
...
uid=33(www-data) gid=33(www-data) groups=33(www-data)
Linux dvwa-564dd5f759-dl8gd 6.10.14-linuxkit ... aarch64 GNU/Linux
```

`;` starts a second command, so the web server runs `id` and `uname` as
`www-data` inside the DVWA pod. This is the moment where a web bug becomes a
workload breach: the blast radius is the pod's filesystem, environment
(`DB_PASSWORD`), and network. Fix: no shell, allow-list input, and a runtime
policy that forbids `exec` in that container (KubeArmor/Falco).

**3. Reflected XSS — attacker script runs in the victim's session**

```
payload: <script>alert(document.cookie)</script>
response body: Hello <script>alert(document.cookie)</script>
```

The payload comes back unescaped, so any JavaScript runs with the site's origin
and can read `document.cookie`. Fix: contextual output encoding, plus CSP.

Raw responses are saved in `demo/evidence/` so the demo can be shown again
without re-running the attack.

### Cleanup

```bash
./cluster/down.sh     # kind delete cluster --name dvwa-lab
```

---

## Notes

- Everything is local: kind cluster inside Docker, images pulled from the public
  registries the DVWA project publishes.
- This app is deliberately vulnerable. Keep it bound to 127.0.0.1 as configured
  and never expose it beyond the lab.
- Problem 1 deck: `slides/DECK.md` holds the same slide text and speaker notes as plain Markdown, so the talk survives without any tool.
