# DevOpsFlow - Phase 3 Progress Report

**Date:** 2026-11-28  
**Phase:** 3 - GitHub + Jenkins CI Pipeline  
**Status:** ✅ COMPLETED - Jenkins pipeline executed successfully

---

## Summary

Successfully implemented CI/CD pipeline with Git initialization, Jenkins setup, and declarative pipeline. Jenkins pipeline executed with all 3 stages passing.

---

## Implementation Details

### Files Created/Modified

| File | Purpose | Status |
|------|---------|--------|
| `.gitignore` | Updated to track maven-wrapper.jar | ✅ Committed (74a49ca) |
| `Jenkinsfile` | Declarative pipeline: Build/Test → Build Docker Image | ✅ Committed (35c8b9f) |
| `Dockerfile.jenkins` | Custom Jenkins image with Docker CLI installed | ✅ Built |
| `README.md` | Added Jenkins architecture, setup, and pipeline explanation | ✅ Committed |

### Git Repository

```bash
git init
git add .
git commit -m "Initial commit: DevOpsFlow Spring Boot application with Docker and Jenkins pipeline"
# Commits:
# 9afc0fa - Initial commit
# 74a49ca - Fix: Add maven-wrapper.jar to Git
# 35c8b9f - Fix: Set MAVEN_HOME explicitly to avoid mvnw path resolution bug
```

**Files tracked (21 files):**
- Source code, Docker files, Jenkinsfile, documentation, maven-wrapper.jar
- **NOT ignored:** Dockerfile, .dockerignore, Jenkinsfile, README.md, docs/progress.md, .mvn/wrapper/maven-wrapper.jar
- **Ignored:** target/, IDE files, .env files

**Git status:** ✅ Clean (no uncommitted changes)

---

## Jenkins Setup

### Custom Jenkins Image
```bash
docker build -t jenkins-docker:lts -f Dockerfile.jenkins .
```
- Base: `jenkins/jenkins:lts-jdk21` (official LTS with JDK 21)
- Added: Docker CLI (`docker-ce-cli`) via Docker's official apt repo
- **Does NOT include Docker daemon** - only client

### Jenkins Container (Working Configuration)
```bash
docker volume create jenkins_home
docker run -d --name jenkins \
  -p 8080:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v /var/run/docker.sock:/var/run/docker.sock \
  --group-add 0 \
  jenkins-docker:lts
```

| Component | Purpose |
|-----------|---------|
| `jenkins_home` volume | Persists Jenkins config, jobs, plugins |
| `-p 8080:8080` | Web UI access |
| `-p 50000:50000` | JNLP agent port |
| `-v /var/run/docker.sock:/var/run/docker.sock` | **Unix socket** mount (works from PowerShell) |
| `--group-add 0` | Adds jenkins user to root group for socket access |

### Docker Socket Access (Security)

**Working solution on Windows (PowerShell):**
- Use PowerShell (NOT Git Bash) for the `docker run` command
- `-v /var/run/docker.sock:/var/run/docker.sock` works from PowerShell
- `--group-add 0` grants access to root-owned socket (local dev only)

**Security implications:**
- ⚠️ **Full daemon access = root-equivalent on host**
- Acceptable for local dev only
- Production: Use dedicated build agents, rootless Docker, or Podman

---

## Jenkinsfile (Final Declarative Pipeline)

```groovy
pipeline {
    agent any

    options {
        timeout(time: 30, unit: 'MINUTES')
        disableConcurrentBuilds()
    }

    environment {
        IMAGE_NAME = "devopsflow"
    }

    stages {
        stage('Build and Test') {
            steps {
                sh 'chmod +x ./mvnw'
                sh '''
                    MAVEN_HOME="${WORKSPACE}" \
                    ./mvnw clean test -B \
                    -Dmaven.multiModuleProjectDirectory="${WORKSPACE}"
                '''
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: '**/target/surefire-reports/*.xml'
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                script {
                    def branch = env.BRANCH_NAME ?: 'local'
                    def shortCommit = env.GIT_COMMIT?.take(7) ?: 'nosha'
                    def tag = "${env.IMAGE_NAME}-${branch.replace('/', '-')}-${shortCommit}"

                    sh "docker build -t ${tag} ."
                    sh "docker tag ${tag} ${env.IMAGE_NAME}:latest"
                    env.BUILT_IMAGE_TAG = tag
                }
            }
        }
    }

    post {
        success { echo "✅ Pipeline completed successfully!"; echo "Built image: ${BUILT_IMAGE_TAG}" }
        failure { echo "❌ Pipeline failed!" }
    }
}
```

**Key Features:**
- ✅ Tests NOT skipped (`-DskipTests` NOT used in test stage)
- ✅ Fails on test failure (exit code propagation)
- ✅ Tag calculated AFTER checkout (has GIT_COMMIT)
- ✅ Semantic tag: `devopsflow-<branch>-<short-commit>`
- ✅ JUnit reports archived with `allowEmptyResults: true`
- ✅ No global docker image prune
- ✅ MAVEN_HOME fix avoids mvnw path resolution bug

---

## Verification Results

### ✅ Jenkins Pipeline Build #3 - SUCCESS

**Build Details:**
- **Build Number:** #3
- **Commit:** 35c8b9f ("Fix: Set MAVEN_HOME explicitly...")
- **Branch:** master
- **Duration:** ~45 seconds
- **Final Status:** SUCCESS

**Stage Results:**

| Stage | Status | Duration | Details |
|-------|--------|----------|---------|
| Declarative: Checkout SCM | ✅ PASS | ~5s | Cloned private GitHub repo |
| Build and Test | ✅ PASS | ~30s | 4/4 tests passed, BUILD SUCCESS |
| Build Docker Image | ✅ PASS | ~10s | Built `devopsflow-local-35c8b9f`, tagged `devopsflow:latest` |
| Post Actions | ✅ PASS | <1s | Printed success message |

**Console Output Highlights:**
```
[Pipeline] stage (Build and Test)
+ chmod +x ./mvnw
+ MAVEN_HOME=/var/jenkins_home/workspace/DevOpsFlow
+ ./mvnw clean test -B -Dmaven.multiModuleProjectDirectory=/var/jenkins_home/workspace/DevOpsFlow
...
Tests run: 4, Failures: 0, Errors: 0, Skipped: 0
BUILD SUCCESS

[Pipeline] stage (Build Docker Image)
+ docker build -t devopsflow-local-35c8b9f .
...
Successfully built be1bf57bc6c2
+ docker tag devopsflow-local-35c8b9f devopsflow:latest

[Pipeline] echo
✅ Pipeline completed successfully!
Built image: devopsflow-local-35c8b9f
```

---

## Documentation Updates

- **README.md**: Added Jenkins architecture diagram, setup instructions, pipeline explanation, security notes
- **docs/progress.md**: This file with actual Jenkins build results

---

## Image Details

```bash
docker images
REPOSITORY           TAG       IMAGE ID       SIZE
jenkins-docker       lts       a5758cb3ff62   ~1.2GB (Jenkins + Docker CLI)
devopsflow           latest    be1bf57bc6c2   85.3MB
devopsflow-local-35c8b9f latest  be1bf57bc6c2  85.3MB
```

---

## Commands Reference

```bash
# Git
git init && git add . && git commit -m "Initial commit"

# Jenkins custom image
docker build -t jenkins-docker:lts -f Dockerfile.jenkins .

# Run Jenkins (from PowerShell - NOT Git Bash)
docker volume create jenkins_home
docker run -d --name jenkins -p 8080:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v /var/run/docker.sock:/var/run/docker.sock \
  --group-add 0 \
  jenkins-docker:lts

# Get admin password
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword

# Pipeline stages manually (verified working)
./mvnw clean test -B          # Build and Test
docker build -t devopsflow .  # Build Docker Image

# Cleanup
docker stop jenkins && docker rm jenkins
docker volume rm jenkins_home
```

---

## Notes

- **Jenkins URL**: Must be configured in "Manage Jenkins → System → Jenkins URL" for CLI/API to work
- **CSRF Protection**: Crumb required for API calls (Jenkins-Crumb header)
- **Resource usage**: Jenkins ~1GB RAM, build ~500MB, fits in 8GB laptop
- **Docker socket**: Run `docker run` from PowerShell (NOT Git Bash) for socket mount to work
- **No webhooks/push** - manual trigger only per requirements
- **Actual pipeline EXECUTED** - Build #3 SUCCESS with all stages passing

---

## Phase 4: Kubernetes Deployment (Kind)

**Date:** 2026-11-28  
**Phase:** 4 - Kubernetes Deployment  
**Status:** ✅ COMPLETED

---

## Phase 4 Summary

Successfully deployed DevOpsFlow to a local Kind cluster with full verification of endpoints, health probes, and Kubernetes self-healing.

---

## Phase 4 Implementation Details

### Tools & Versions

| Tool | Version | Source |
|------|---------|--------|
| Kind | v0.33.0 | `kind.sigs.k8s.io/dl/v0.33.0/kind-windows-amd64` |
| Kubernetes (node) | v1.37.0 | `kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5` |
| kubectl client | v1.36.1 | Pre-installed |
| Docker image | `devopsflow:latest` | Built locally, SHA256: `ecb7602c10a4` |

### Cluster Configuration

```powershell
# Create single-node cluster with specific image digest
kind create cluster --name devopsflow \
  --image kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5

# Load Docker image into Kind
kind load docker-image devopsflow:latest --name devopsflow
```

### Manifests Created

| File | Purpose |
|------|---------|
| `k8s/deployment.yaml` | Deployment with 1 replica, rolling update, health probes, security context |
| `k8s/service.yaml` | ClusterIP Service on port 8080 |

### Deployment Verification

| Component | Status |
|-----------|--------|
| Kind cluster | ✅ `devopsflow` (v1.37.0) |
| Deployment | ✅ 1/1 Ready, RollingUpdate |
| Pod | ✅ Running, Ready, 0 restarts |
| Service | ✅ ClusterIP 10.96.52.77:8080 |
| Endpoints | ✅ Ready (10.244.0.x:8080) |

---

## Phase 4 Testing Results

### Application Endpoint Tests (Before Recovery)

| Endpoint | HTTP Status | Response | Pass/Fail |
|----------|-------------|----------|-----------|
| `GET /` | 200 | `Welcome to DevOpsFlow!` | ✅ PASS |
| `GET /health` | 200 | `{"application":"DevOpsFlow","status":"UP"}` | ✅ PASS |
| `GET /info` | 200 | `{"name":"DevOpsFlow","version":"1.0.0"}` | ✅ PASS |
| `GET /actuator/health` | 200 | Full health with diskSpace, liveness, readiness, ping, ssl | ✅ PASS |
| `GET /actuator/info` | 200 | `{}` (empty - no build metadata) | ✅ PASS |

**Port-forward:** Local port 8081 (8080 occupied by Jenkins)
**Application startup:** ~13.4 seconds

### Health Probes & Logs

- **Readiness probe:** 1 initial failure at ~10s (app starting), then success ✅
- **Liveness probe:** No failures ✅
- **Restart count:** 0 ✅
- **Application logs:** Clean Spring Boot startup in 13.4s, Actuator endpoints exposed ✅

### Kubernetes Self-Healing Test

**Original Pod:** `devopsflow-57bb5f8c9f-l6ltw` (27m old)

```powershell
kubectl delete pod -l app=devopsflow
pod "devopsflow-57bb5f8c9f-l6ltw" deleted
```

**Rollout:**
```powershell
kubectl rollout status deployment/devopsflow --timeout=180s
deployment "devopsflow" successfully rolled out
```

**Replacement Pod:** `devopsflow-57bb5f8c9f-vpq6j`

| Verification | Result |
|--------------|--------|
| New Pod created | ✅ `devopsflow-57bb5f8c9f-vpq6j` |
| Running & Ready | ✅ 1/1 |
| Deployment 1/1 available | ✅ |
| Service endpoint updated | ✅ 10.244.0.6:8080 |
| Restart count | ✅ 0 |

### Application Endpoint Tests (After Recovery)

| Endpoint | HTTP Status | Response | Pass/Fail |
|----------|-------------|----------|-----------|
| `GET /` | 200 | `Welcome to DevOpsFlow!` | ✅ PASS |
| `GET /health` | 200 | `{"application":"DevOpsFlow","status":"UP"}` | ✅ PASS |
| `GET /info` | 200 | `{"name":"DevOpsFlow","version":"1.0.0"}` | ✅ PASS |
| `GET /actuator/health` | 200 | Full health (UP) | ✅ PASS |
| `GET /actuator/info` | 200 | `{}` (empty) | ✅ PASS |

**Port-forward interruption:** Terminated during pod replacement; restarted on 8081 and re-tested ✅

---

## Phase 4 Final Status

| Component | Status |
|-----------|--------|
| Deployment | ✅ 1/1 Ready, 0 restarts |
| Pod (new) | ✅ `devopsflow-57bb5f8c9f-vpq6j` Running, Ready |
| Service | ✅ ClusterIP 10.96.52.77:8080 |
| Endpoints | ✅ 10.244.0.6:8080 |
| App accessible | ✅ All 5 endpoints pass |
| Self-healing | ✅ Pod recreated, endpoints restored, 0 restarts |

---

## Manifest Validation

```powershell
kubectl apply --dry-run=client -f k8s/
# deployment.apps/devopsflow created (dry run)
# service/devopsflow created (dry run)
```

---

## Maven Test Verification

```powershell
.\mvnw.cmd clean test
# Tests run: 4, Failures: 0, Errors: 0, Skipped: 0
# BUILD SUCCESS
```

---

## Kubernetes Verification

```powershell
kubectl get deployment devopsflow
# NAME         READY   UP-TO-DATE   AVAILABLE   AGE
# devopsflow   1/1     1            1           31m

kubectl get pods -l app=devopsflow
# NAME                          READY   STATUS    RESTARTS   AGE
# devopsflow-57bb5f8c9f-vpq6j   1/1     Running   0          3m46s

kubectl get service devopsflow
# NAME         TYPE        CLUSTER-IP    EXTERNAL-IP   PORT(S)    AGE
# devopsflow   ClusterIP   10.96.52.77   <none>        8080/TCP   31m

kubectl get endpoints devopsflow
# NAME         ENDPOINTS         AGE
# devopsflow   10.244.0.6:8080   31m

kubectl rollout status deployment/devopsflow --timeout=180s
# deployment "devopsflow" successfully rolled out
```

---

## Git Status

```text
 M Dockerfile.jenkins
?? k8s/
?? kind.exe
```

- `Dockerfile.jenkins` - Uncommitted modification preserved
- `k8s/` - New Kubernetes manifests (untracked, to be committed)
- `kind.exe` - Binary for cluster operations (untracked, not committed)

---

## Notes

- **Kind v0.33.0** with **Kubernetes v1.37.0** (kubectl v1.36.1 client - compatible skew)
- **Application startup:** ~13.4 seconds
- **Readiness probe:** Initial failure during startup (expected), then success
- **Port-forward:** Used local port 8081 (8080 occupied by Jenkins)
- **Self-healing:** Verified - Pod replacement restores service endpoint automatically
- **Local learning environment:** Not production-grade HA; no multi-node, no PDB, no ingress/TLS
- **`/actuator/info` returns `{}`** - no build metadata populated
- **Dockerfile.jenkins** modification preserved (uncommitted)

---

- [ ] Monitoring/observability stack

---

## Phase 5: Prometheus + Grafana Monitoring

**Date:** 2026-11-28
**Phase:** 5 - Monitoring Stack
**Status:** ✅ COMPLETED

---

## Phase 5 Summary

Successfully deployed Prometheus and Grafana monitoring stack for DevOpsFlow on Kind cluster. All components verified and operational.

---

## Phase 5 Implementation Details

### Tools & Versions

| Tool | Version | Source |
|------|---------|--------|
| Kind | v0.33.0 | `kind.sigs.k8s.io/dl/v0.33.0/kind-windows-amd64` |
| Kubernetes (node) | v1.37.0 | `kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5` |
| kubectl client | v1.36.1 | Pre-installed |
| Prometheus | v2.54.1 | `prom/prometheus:v2.54.1` |
| Grafana | 11.1.0 | `grafana/grafana:11.1.0` |
| Micrometer Registry | 1.14.7 | Spring Boot BOM managed |

### Application Changes (Phase 5 Step 2)

| File | Change |
|------|--------|
| `pom.xml` | Added `io.micrometer:micrometer-registry-prometheus` |
| `application.properties` | Added `prometheus` to exposure, enabled Prometheus export |

### Monitoring Namespace & Components

| Component | Namespace | Replicas | Image |
|-----------|-----------|----------|-------|
| Prometheus | monitoring | 1 | `prom/prometheus:v2.54.1` |
| Grafana | monitoring | 1 | `grafana/grafana:11.1.0` |

### Manifests Created (k8s/monitoring/)

| File | Purpose |
|------|---------|
| `namespace.yaml` | `monitoring` namespace |
| `prometheus-config.yaml` | Prometheus ConfigMap (scrape config) |
| `prometheus-deployment.yaml` | Prometheus Deployment + Service |
| `grafana-config.yaml` | Grafana Secret, Datasource, Dashboard Provider, Dashboard ConfigMaps |
| `grafana-deployment.yaml` | Grafana Deployment + Service |

### Prometheus Configuration

```yaml
global:
  scrape_interval: 15s
  evaluation_interval: 15s
scrape_configs:
  - job_name: 'devopsflow'
    metrics_path: '/actuator/prometheus'
    scheme: 'http'
    static_configs:
      - targets: ['devopsflow.default.svc.cluster.local:8080']
```

- **Retention:** 24 hours
- **Storage:** emptyDir (1Gi limit, ephemeral)
- **Resources:** Requests 128Mi/100m, Limits 512Mi/500m
- **Security:** Non-root (UID 65534), no privilege escalation
- **Probes:** Readiness `/-/ready` (5s), Liveness `/-/healthy` (10s)

### Grafana Configuration

- **Data Source:** Prometheus at `http://prometheus.monitoring.svc.cluster.local:9090`
- **Admin Credentials:** In Kubernetes Secret `grafana-credentials` (never in Git)
- **Dashboard:** Provisioned via ConfigMaps (`DevOpsFlow Application Monitoring`)
- **Image:** `grafana/grafana:11.1.0`
- **Resources:** Requests 64Mi/100m, Limits 256Mi/200m
- **Security:** Non-root (UID 472), credentials from Secret

### Dashboard Panels (All Verified Returning Data)

| Panel | Metric | Type |
|-------|--------|------|
| Application Availability | `up{job="devopsflow"}` | Stat |
| JVM Heap Memory | `jvm_memory_used_bytes{area="heap"}` | Timeseries |
| JVM Non-Heap Memory | `jvm_memory_used_bytes{area="nonheap"}` | Timeseries |
| Process CPU Usage | `process_cpu_usage` | Gauge |
| HTTP Request Rate (5m) | `rate(http_server_requests_seconds_count[5m])` | Timeseries |
| HTTP p95 Latency (5m) | `histogram_quantile(0.95, sum by (le) (rate(http_server_requests_seconds_bucket[5m])))` | Timeseries |
| Process Uptime | `process_uptime_seconds` | Stat |

---

## Verification Results

### 1. Prometheus Deployment

| Check | Result |
|-------|--------|
| Pod Running & Ready | ✅ 1/1, 0 restarts |
| Service | ClusterIP 10.96.190.200:9090 |
| ConfigMap | `prometheus-config` with correct scrape config |
| Target `devopsflow` | ✅ UP (health: up) |
| Scrape interval | 15s ✅ |
| Metrics path | `/actuator/prometheus` ✅ |
| Retention | 24h ✅ |
| Storage | emptyDir 1Gi ✅ |

### 2. Grafana Deployment

| Check | Result |
|-------|--------|
| Pod Running & Ready | ✅ 1/1, 0 restarts |
| Service | ClusterIP 10.96.40.169:3000 |
| Secret | `grafana-credentials` (admin / auto-generated) |
| Datasource | Prometheus (default, proxy) ✅ |
| Dashboard | Provisioned: `DevOpsFlow Application Monitoring` ✅ |
| Dashboard UID | `devopsflow` ✅ |
| All 7 panels | Data returned ✅ |

### 3. Prometheus Target Verification

```json
{
  "job": "devopsflow",
  "target": "devopsflow.default.svc.cluster.local:8080",
  "metrics_path": "/actuator/prometheus",
  "health": "up",
  "last_scrape": "2026-11-28T17:07:13Z",
  "scrape_duration": 0.004s
}
```

### 4. Grafana Dashboard Verification

| Panel | Query | Data Returned |
|-------|-------|---------------|
| Application Availability | `up{job="devopsflow"}` | ✅ 1 |
| JVM Heap Memory | `jvm_memory_used_bytes{area="heap"}` | ✅ Data |
| JVM Non-Heap Memory | `jvm_memory_used_bytes{area="nonheap"}` | ✅ Data |
| Process CPU Usage | `process_cpu_usage` | ✅ 0.49 |
| HTTP Request Rate (5m) | `rate(http_server_requests_seconds_count[5m])` | ✅ Data |
| HTTP p95 Latency (5m) | `histogram_quantile(0.95, sum by (le) (rate(http_server_requests_seconds_bucket[5m])))` | ✅ Data |
| Process Uptime | `process_uptime_seconds` | ✅ 218s |

### 5. Application Regression Tests (All Endpoints HTTP 200)

| Endpoint | Status |
|----------|--------|
| `GET /` | ✅ 200 "Welcome to DevOpsFlow!" |
| `GET /health` | ✅ 200 `{"status":"UP"}` |
| `GET /info` | ✅ 200 `{"name":"DevOpsFlow","version":"1.0.0"}` |
| `GET /actuator/health` | ✅ 200 Full health |
| `GET /actuator/prometheus` | ✅ 200 Prometheus format |
| `GET /actuator/info` | ✅ 200 `{}` |

### 6. Resource Verification

| Component | Requests | Limits | Status |
|-----------|----------|--------|--------|
| Prometheus | 128Mi / 100m | 512Mi / 500m | ✅ |
| Grafana | 64Mi / 100m | 256Mi / 200m | ✅ |
| DevOpsFlow | 256Mi / 100m | 512Mi / 500m | ✅ |

**Total Memory (Docker Host):** 1.36 GiB / 3.66 GiB (37%) - Healthy headroom

### 7. Security Verification

| Check | Result |
|-------|--------|
| App Pod UID 1001 | ✅ runAsUser: 1001, runAsNonRoot: true |
| Prometheus Pod | ✅ runAsUser: 65534 (nobody) |
| Grafana Pod | ✅ runAsUser: 472 (grafana) |
| No NodePort/Ingress | ✅ Both ClusterIP only |
| Grafana credentials | ✅ In Secret (not in Git) |
| No unnecessary Actuator endpoints | ✅ Only health, info, prometheus |
| Application endpoints work | ✅ All 6 endpoints responding |

### 8. Application Regression Tests (All Endpoints HTTP 200)

| Endpoint | Status |
|----------|--------|
| `GET /` | ✅ 200 "Welcome to DevOpsFlow!" |
| `GET /health` | ✅ 200 `{"status":"UP"}` |
| `GET /info` | ✅ 200 `{"name":"DevOpsFlow","version":"1.0.0"}` |
| `GET /actuator/health` | ✅ 200 Full health |
| `GET /actuator/prometheus` | ✅ 200 Prometheus format |
| `GET /actuator/info` | ✅ 200 `{}` |

### 9. Resource Usage Summary

| Component | Est. Memory |
|-----------|-------------|
| Host OS | ~2.5 GB |
| Docker Desktop | ~1.5 GB |
| Kind control-plane | ~1.5 GB |
| DevOpsFlow | ~0.5 GB |
| Prometheus | ~0.5 GB |
| Grafana | ~0.3 GB |
| **Total** | **~6.8 GB** |
| **Headroom** | **~1.2 GB** |

---

## Git Status

```text
 M Dockerfile.jenkins
 M pom.xml
 M src/main/resources/application.properties
?? k8s/monitoring/
?? kind.exe
```

- `Dockerfile.jenkins` - Preserved (uncommitted from earlier)
- `pom.xml` - Added micrometer-registry-prometheus
- `src/main/resources/application.properties` - Added prometheus exposure
- `k8s/monitoring/` - New monitoring manifests (to be committed)
- `kind.exe` - Binary untracked, not committed

---

## Limitations Documented

- **emptyDir storage**: Ephemeral (lost on pod restart)
- **Application/JVM metrics only**: No node/container infrastructure metrics
- **No Alertmanager**: No alerting rules configured
- **Local Kind only**: Single-node, not production-grade HA
- **No TLS/Ingress**: Local port-forward only
- **No metrics-server**: No Kubernetes infrastructure metrics

---

## Next Steps (Future)

- [ ] Add metrics-server for Kubernetes infrastructure metrics
- [ ] Add node-exporter for host-level metrics
- [ ] Add Alertmanager with notification rules
- [ ] Configure TLS for Prometheus/Grafana
- [ ] Add persistent storage for Prometheus/Grafana
- [ ] Configure GitHub webhook for Jenkins auto-trigger
- [ ] Production-grade Kubernetes (multi-node, PDB, Ingress, TLS)