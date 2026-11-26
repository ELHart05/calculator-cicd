# calculator-cicd

A microservice calculator that ships through a complete delivery pipeline:
containerised services, CI/CD on a self-hosted runner, a Kubernetes deployment,
metrics in Prometheus and Grafana, service-level objectives with error-budget
alerting, and GitOps with Argo CD.

The application is kept deliberately simple so the operational parts stay in
focus. It is a REST calculator split into five Node.js services. The
`calculator` service parses an expression and calls the four arithmetic services
over the cluster network:

```
client  --POST /-->  calculator  -->  sum / sub / mul / div

(5+6)*2  ->  calculator calls sum(5,6)=11, then mul(11,2)=22
```

Every service exposes `/health` for probes and `/metrics` for Prometheus. Each
one can also inject faults through environment variables (`ERROR_RATE`,
`WORK_MS`, `DELAY_MS`, `TIMEOUT_MS`), so quality of service and resilience can be
measured under load rather than assumed.

## Features

**Delivery pipeline**

- A GitHub Actions workflow (`test`, then `build`, then `deploy`) that runs on a
  self-hosted runner, which lets it reach a local Kubernetes cluster.
- A unit-test gate that stops a broken image before it ever reaches the cluster.
- Image tags that match the commit SHA, so every running pod is traceable back
  to the exact code it came from.
- Operational levers for availability and latency: replicas, readiness and
  liveness probes, zero-downtime rolling updates, CPU requests and limits, and a
  Horizontal Pod Autoscaler.

**Observability and SLOs**

- Each service publishes its own metrics, and Prometheus scrapes every pod
  directly, which keeps the per-pod counters accurate.
- A provisioned Grafana dashboard shows the calculator's throughput, p95 latency
  and error ratio.
- A service-level indicator, objective and error budget, backed by
  multi-burn-rate, multi-window alerts (a warning at twice the budget burn, a
  page at ten times).

**GitOps**

- Argo CD keeps the cluster equal to Git. The pipeline only writes an image tag
  to the repository; Argo CD pulls the change and applies it, with self-heal and
  drift detection.
- The CI system holds no cluster credentials, so nothing outside the cluster can
  push to it.
- A bad release is rolled back by reverting the commit. Argo CD pulls the revert
  and restores the previous state.

## Repository layout

```
services/            Five Node.js services (calculator, sum, sub, mul, div)
  <svc>/server.js      HTTP handler and fault injection
  <svc>/metrics.js     Prometheus counters and histograms
  <svc>/Dockerfile     Multi-stage build: a test stage that gates a slim runtime stage
k8s/                 Kubernetes manifests
  calculator.yaml      Deployments and NodePort Services (untagged images)
  kustomization.yaml   One image tag (newTag) stamped on all five images
  namespace.yaml
monitoring/
  prometheus/          Scrape config with recording and alerting rules
  grafana/             Provisioned "Calculator QoS" dashboard
gitops/
  application.yaml     Argo CD Application (source: this repo, path: k8s/)
.github/workflows/
  cicd.yml             The pipeline: test, build, and update manifests
scripts/             Helper scripts (Argo CD setup, reset, image load, load test)
tools/               start-runner.sh, the self-hosted runner helper
```

## Requirements

- Docker
- [kind](https://kind.sigs.k8s.io/) for a local Kubernetes cluster, and `kubectl`
- A self-hosted GitHub Actions runner registered to this repository
  (`tools/start-runner.sh`)

The setup targets a single-node `kind` cluster. Images are loaded into the node
with `kind load docker-image`, and the scripts use the `kind-calculator`
context.

## Running it locally

```bash
# 1. Create the namespace, then build the five images and deploy them
kubectl apply -f k8s/namespace.yaml
kubectl apply -k k8s/

# 2. Bring up Prometheus and Grafana
kubectl apply -f monitoring/

# 3. Install Argo CD and point it at this repository
scripts/setup-argocd.sh
kubectl apply -f gitops/application.yaml

# 4. Start the runner so pushes trigger the pipeline
tools/start-runner.sh
```

Once everything is up, the services and dashboards are published on fixed node
ports:

| Component  | NodePort |
|------------|----------|
| calculator | 31000    |
| sum        | 31001    |
| sub        | 31002    |
| mul        | 31003    |
| div        | 31004    |
| Argo CD UI | 31080    |
| Prometheus | 31090    |
| Grafana    | 31091    |

```bash
curl -X POST localhost:31000 -d '(5+6)*2'   # returns 22
```

## How a release flows

```
git push
   |
   v
GitHub Actions on the self-hosted runner
   test  ->  build  ->  kind load  ->  write the image tag to k8s/kustomization.yaml
                                        (bot commit, marked [skip ci])
   |
   v
Argo CD sees the new commit and syncs the cluster to Git
   |
   v
Prometheus, Grafana and the SLO alerts report on the result
```

A single code change produces two commits: the developer commit, which the
pipeline builds and tags with its SHA, and the bot commit that records the
resulting image tag. The bot commit carries `[skip ci]`, and the workflow
ignores changes under `k8s/`, so writing the tag back to Git never starts
another build.

## Author

ALLAOUA Okba
