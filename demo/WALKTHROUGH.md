# Live demo script — 3-4 minutes

Setup once: `./cluster/up.sh` (about 2 minutes on a warm machine).

## 0. Show the cluster (20 s)

```bash
kubectl --context kind-dvwa-lab get nodes
kubectl --context kind-dvwa-lab -n dvwa get pods,svc
```

Say: one kind node, two deployments, a ClusterIP service for MariaDB and a
NodePort on 30080 for DVWA. The init container holds DVWA until MariaDB accepts
connections, so no race on first start.

## 1. SQL Injection (60 s)

Browser: <http://127.0.0.1:30080> -> login `admin` / `password` -> **DVWA Security** = low
-> **SQL Injection**.

Enter `1` -> normal row. Then:

```
1' UNION SELECT user, password FROM users #
```

Say: the field is concatenated into the query, so the UNION adds the users table
to the result. Five accounts and MD5 hashes, no authentication needed.

## 2. Command Injection (60 s)

**Command Injection**, enter:

```
127.0.0.1; id; uname -a
```

Say: the module builds `ping -c 4 $target`; the semicolon ends that command and
starts another. `uid=33(www-data)` and the pod hostname prove execution inside
the DVWA container. From here the attacker reads the environment, which holds
the database password.

## 3. Reflected XSS (60 s)

**XSS (Reflected)**, enter:

```html
<script>alert(document.cookie)</script>
```

Say: the payload is echoed into the page unescaped. The dialog shows the session
cookie, so script from a crafted link runs in the victim's origin.

## 4. Close (20 s)

Say: same theme as the deck — admission control would not stop any of these;
they need input handling in the app and runtime policy around the container.
KubeArmor can block `exec` and file writes in this pod; Falco would alert on the
shell that follows.

## Terminal-only variant

```bash
./demo/attacks.sh
```

Prints the same three results with the payload, the server-side query and the
evidence, and saves raw responses to `demo/evidence/`.
