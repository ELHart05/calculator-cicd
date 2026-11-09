# Calculator lab kit 2

Files of lab 2: observability, SLOs and GitOps. Follow the lab handout.

Copy the content of this folder into your repository calculator-cicd. Accept the overwrite.

* services/*/server.js, metrics.js, Dockerfile: the five services now expose /metrics and accept ERROR_RATE
* monitoring/: Prometheus and Grafana (part A)
* gitops/: files you copy in part B (kustomization, application, pipeline)
* scripts/: pull-images.sh, reset-lab.sh, load.sh, setup-argocd.sh

Run the scripts from Git Bash on Windows, or from a terminal on Linux.
