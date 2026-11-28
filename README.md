# DevOpsFlow

A Spring Boot 3.5.x application for DevOps workflow management.

## Requirements

- Java 21+ (tested with Java 26)
- Maven Wrapper included (no separate Maven installation required)
- Docker (for containerized deployment)

## Endpoints

| Method | Path | Description |
|--------|------|-------------|
| GET | `/` | Welcome message |
| GET | `/health` | Simple health check |
| GET | `/info` | Application name and version |
| GET | `/actuator/health` | Spring Boot Actuator health endpoint |
| GET | `/actuator/info` | Spring Boot Actuator info endpoint |

## Quick Start (Local)

```bash
# Build and run tests
.\mvnw.cmd test

# Run the application
.\mvnw.cmd spring-boot:run
```

The application will start on `http://localhost:8080`.

## Docker Deployment

### Docker Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        DOCKER IMAGE                             │
│  ┌──────────────────────┐    ┌──────────────────────────────┐  │
│  │    BUILD STAGE       │    │      RUNTIME STAGE           │  │
│  │  maven:3.9.9-eclipse │    │  eclipse-temurin:21-jre-alpine│  │
│  │  temurin-21 (JDK)    │    │  (JRE only, ~40MB)           │  │
│  │                      │    │                              │  │
│  │  1. Copy wrapper     │    │  1. Create non-root user     │  │
│  │  2. Download deps    │    │  2. Copy JAR from builder    │  │
│  │  3. Compile & package│    │  3. Run as appuser (UID 1001)│  │
│  └──────────┬───────────┘    └──────────────┬────────────────┘  │
│             │                               │                   │
│             └──── COPY JAR ─────────────────┘                   │
└─────────────────────────────────────────────────────────────────┘
```

**Multi-stage build benefits:**
- **Build stage**: Full JDK + Maven for compilation (~600MB)
- **Runtime stage**: JRE only on Alpine Linux (~40MB)
- **Result**: Small, secure production image without build tools

### Dockerfile Explanation (Beginner-Friendly)

| Instruction | Purpose |
|-------------|---------|
| `FROM maven:3.9.9-eclipse-temurin-21 AS builder` | Start with an image that has Maven + JDK 21 for building |
| `WORKDIR /app` | Set working directory inside container |
| `COPY .mvn/ .mvn/ && COPY mvnw pom.xml ./` | Copy Maven wrapper and config first (cached layer) |
| `RUN ./mvnw dependency:go-offline -B` | Download all dependencies (cached if pom.xml unchanged) |
| `COPY src/ src/` | Copy source code |
| `RUN ./mvnw package -DskipTests -B` | Build the JAR file |
| `FROM eclipse-temurin:21-jre-alpine AS runtime` | Switch to lightweight JRE-only image |
| `RUN addgroup -g 1001 -S appgroup && adduser -u 1001 -S appuser -G appgroup` | Create non-root user for security |
| `COPY --from=builder /app/target/devopsflow-1.0.0.jar app.jar` | Copy built JAR from build stage |
| `RUN chown appuser:appgroup app.jar` | Give ownership to non-root user |
| `USER appuser` | Switch to non-root user |
| `EXPOSE 8080` | Document that app listens on port 8080 |
| `HEALTHCHECK ...` | Define health check using actuator endpoint |
| `ENTRYPOINT ["java", "-jar", "app.jar"]` | Start the application |

### Build the Image

```bash
docker build -t devopsflow .
```

### Run the Container

```bash
# Run in background, map port 8080
docker run -d --name devopsflow-app -p 8080:8080 devopsflow
```

### Verify Endpoints

```bash
curl http://localhost:8080/
curl http://localhost:8080/health
curl http://localhost:8080/info
curl http://localhost:8080/actuator/health
```

### Check Health Status

```bash
# Docker health check status
docker inspect devopsflow-app --format='{{.State.Health.Status}}'

# View logs
docker logs devopsflow-app
```

### Stop and Remove

```bash
docker stop devopsflow-app
docker rm devopsflow-app
```

### Troubleshooting

| Issue | Solution |
|-------|----------|
| Port 8080 already in use | Use different port: `docker run -p 8081:8080 devopsflow` |
| Container exits immediately | Check logs: `docker logs <container-name>` |
| Health check failing | Verify actuator endpoint: `curl http://localhost:8080/actuator/health` |
| Permission denied | Ensure running as non-root (UID 1001) - check with `docker exec <name> whoami` |
| Build fails on dependency download | Check network connectivity to Maven Central |

## Project Structure

```
devopsflow/
├── .gitignore
├── .dockerignore
├── Dockerfile
├── mvnw
├── mvnw.cmd
├── .mvn/wrapper/maven-wrapper.properties
├── pom.xml
├── README.md
├── src/
│   ├── main/
│   │   ├── java/com/devopsflow/
│   │   │   ├── DevOpsFlowApplication.java
│   │   │   └── controller/
│   │   │       ├── WelcomeController.java
│   │   │       ├── HealthController.java
│   │   │       └── InfoController.java
│   │   └── resources/
│   │       └── application.properties
│   └── test/
│       └── java/com/devopsflow/
│           ├── DevOpsFlowApplicationTests.java
│           └── controller/
│               ├── WelcomeControllerTest.java
│               ├── HealthControllerTest.java
│               └── InfoControllerTest.java
├── target/
│   └── devopsflow-1.0.0.jar
└── docs/
    └── progress.md
```

## CI/CD Pipeline (Jenkins)

### Jenkins Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          JENKINS PIPELINE                                   │
│                                                                              │
│  ┌──────────────┐    ┌──────────────────────┐    ┌──────────────────────┐   │
│  │  CHECKOUT    │───▶│  BUILD AND TEST      │───▶│  BUILD DOCKER IMAGE  │   │
│  │              │    │                      │    │                      │   │
│  │  • Clone     │    │  • ./mvnw clean test │    │  • docker build      │   │
│  │    source    │    │    -B                │    │    -t tag .          │   │
│  │              │    │  • Archive JUnit     │    │  • Tag as latest     │   │
│  └──────────────┘    │    reports           │    └──────────────────────┘   │
│                      └──────────────────────┘                                  │
│                                                                              │
│  Requirements:                                                               │
│  • Jenkins with Docker CLI (custom image: jenkins-docker:lts)               │
│  • Host Docker daemon accessible (Docker Desktop on Windows)                │
│  • Java 21, Maven Wrapper in project                                        │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Jenkins Setup (Local)

**1. Build custom Jenkins image with Docker CLI:**
```bash
docker build -t jenkins-docker:lts -f Dockerfile.jenkins .
```

**2. Run Jenkins container:**
```bash
docker volume create jenkins_home
docker run -d --name jenkins \
  -p 8080:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v //var/run/docker.sock:/var/run/docker.sock \
  jenkins-docker:lts
```

**3. Access Jenkins UI:**
- Open http://localhost:8080
- Initial admin password: `docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword`
- Complete setup wizard (install suggested plugins)

**4. Create Pipeline Job:**
- New Item → Pipeline → Name: `DevOpsFlow`
- Pipeline → Definition: "Pipeline script from SCM" → SCM: Git
- Repository URL: (your GitHub URL) or local path
- Script Path: `Jenkinsfile`
- Save

**5. Run Pipeline:**
- Click "Build Now" on job page

### Jenkinsfile Explanation (Beginner-Friendly)

| Stage | Purpose |
|-------|---------|
| `Checkout` | Clone source code from Git into Jenkins workspace |
| `Build and Test` | Run `./mvnw clean test -B` - compiles, runs all tests, fails if any test fails |
| `Build Docker Image` | Build Docker image using project Dockerfile, tag with branch+commit |

**Key Pipeline Features:**
- **Declarative syntax** - easy to read and maintain
- **Tests NOT skipped** - pipeline fails on test failure
- **Docker socket access** - Jenkins container uses host Docker daemon
- **Semantic tagging** - `devopsflow-<branch>-<short-commit>`
- **Cleanup** - removes dangling images after build

### Docker Socket Access (Security Note)

**How it works on Windows:**
- Docker Desktop runs a Linux VM with the Docker daemon
- `-v //var/run/docker.sock:/var/run/docker.sock` mounts the daemon socket
- Jenkins container can now run `docker` commands against the host daemon

**Security implications:**
- ⚠️ **Full Docker daemon access** = root-equivalent on host
- Anyone with Jenkins build permissions can run any container
- **Mitigations for production:**
  - Use dedicated build agents (not controller)
  - Restrict who can configure/run pipelines
  - Consider rootless Docker or Podman
  - For local dev only - acceptable risk

### Running Pipeline Manually (Without Jenkins)

```bash
# 1. Checkout (already done if you have the repo)
git clone <repo-url> && cd devopsflow

# 2. Build and Test
./mvnw clean test -B

# 3. Build Docker Image
docker build -t devopsflow .
```

## Dependencies

- Spring Boot Starter Web
- Spring Boot Starter Actuator
- Spring Boot Starter Test (JUnit 5, MockMvc, AssertJ)

## Configuration

Main configuration in `src/main/resources/application.properties`:

- Application name and version
- Server port (default: 8080)
- Actuator endpoints exposed: health, info
- Logging levels

## Testing

Run all tests:
```bash
.\mvnw.cmd test
```

Tests use JUnit 5 with MockMvc for controller testing.

## Kubernetes Deployment (Kind)

### Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        KUBERNETES DEPLOYMENT                                │
│                                                                              │
│  ┌──────────────────┐    ┌──────────────────────┐    ┌──────────────────┐   │
│  │  DOCKER IMAGE    │───▶│  KIND CLUSTER        │───▶│  SERVICE         │   │
│  │  devopsflow:     │    │  (1 control-plane)   │    │  ClusterIP       │   │
│  │  latest          │    │  devopsflow:latest   │    │  8080/TCP        │   │
│  └──────────────────┘    │                      │    └────────┬─────────┘   │
│                          │  • Deployment (1)    │             │             │
│                          │  • Readiness/Liveness│             │             │
│                          │    probes            │             │             │
│                          │  • Non-root (UID 1001)            │             │
│                          └──────────────────────┘             │             │
│                                                                              │
│  External access via: kubectl port-forward svc/devopsflow 8081:8080        │
└─────────────────────────────────────────────────────────────────────────────┘
```

- Spring Boot application packaged as a Docker image (`devopsflow:latest`)
- Local Kind cluster running Kubernetes v1.37.0
- Deployment manages one application replica with rolling updates
- ClusterIP Service exposes the application internally on port 8080
- Readiness and liveness probes use `/actuator/health`
- Container runs as non-root (UID 1001) with dropped capabilities

### Kubernetes Deployment Instructions

**Prerequisites:**
- Docker image `devopsflow:latest` built and available locally
- Kind cluster created (see below)
- Image loaded into Kind

**Cluster Setup (one-time):**
```powershell
# Create Kind cluster (only if not already created)
kind create cluster --name devopsflow --image kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5

# Load Docker image into Kind
kind load docker-image devopsflow:latest --name devopsflow
```

**Deploy Application:**
```powershell
# Apply Kubernetes manifests
kubectl apply -f k8s/

# Wait for rollout to complete
kubectl rollout status deployment/devopsflow --timeout=180s

# Verify deployment
kubectl get pods -l app=devopsflow
kubectl get services devopsflow
```

**Access Application:**
```powershell
# Port-forward Service (port 8081 used locally because 8080 is occupied by Jenkins)
kubectl port-forward svc/devopsflow 8081:8080
```

> **Note:** The cluster creation command is for initial setup only. If the cluster already exists, skip to loading the image and applying manifests. The Kubernetes Service itself runs on port 8080; port 8081 is used locally only because port 8080 was occupied by Jenkins on the host.

### Endpoint Testing

| Endpoint | URL (via port-forward) | Description |
|----------|------------------------|-------------|
| `GET /` | `http://localhost:8081/` | Welcome message |
| `GET /health` | `http://localhost:8081/health` | Simple health check |
| `GET /info` | `http://localhost:8081/info` | Application name and version |
| `GET /actuator/health` | `http://localhost:8081/actuator/health` | Detailed health status |
| `GET /actuator/info` | `http://localhost:8081/actuator/info` | Application info (empty `{}` - no build metadata) |

### Kubernetes Features Implemented

| Feature | Configuration |
|---------|---------------|
| **Deployment** | 1 replica, RollingUpdate (maxSurge: 1, maxUnavailable: 0) |
| **Service** | ClusterIP, port 8080, selector `app=devopsflow` |
| **Resources** | Requests: 256Mi/100m, Limits: 512Mi/500m |
| **Security** | Non-root (UID 1001), capabilities dropped, no privilege escalation |
| **Health Probes** | Readiness: /actuator/health (delay 10s, period 10s), Liveness: /actuator/health (delay 30s, period 20s) |
| **Self-Healing** | Verified: Pod deletion triggers replacement, Service endpoint restored |

> **Note:** This is a local Kind learning environment. It does not provide production-grade high availability, multi-node redundancy, or guaranteed zero downtime. For production, use managed Kubernetes (EKS, GKE, AKS), multiple replicas, pod disruption budgets, and proper ingress/TLS.

## Monitoring (Prometheus + Grafana)

### Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         MONITORING STACK                                    │
│                                                                              │
│  ┌──────────────────┐    ┌──────────────────────┐    ┌──────────────────┐   │
│  │  DEVOPSFLOW APP  │───▶│  PROMETHEUS          │───▶│  GRAFANA         │   │
│  │  :8080           │    │  :9090               │    │  :3000           │   │
│  │  /actuator/      │    │  15s scrape          │    │  7 panels        │   │
│  │  prometheus      │    │  24h retention       │    │  Prometheus DS   │   │
│  └──────────────────┘    └──────────┬───────────┘    └──────────────────┘   │
│                                     │                                     │
│                                     ▼                                     │
│                            ┌──────────────────┐                           │
│                            │  NAMESPACE       │                           │
│                            │  monitoring      │                           │
│                            └──────────────────┘                           │
└─────────────────────────────────────────────────────────────────────────────┘
```

- Spring Boot application exposes Prometheus metrics at `/actuator/prometheus`
- Prometheus scrapes metrics every 15 seconds, retains for 24 hours
- Grafana connects to Prometheus as data source
- Pre-provisioned dashboard: `DevOpsFlow Application Monitoring` (7 panels)
- All components run in dedicated `monitoring` namespace

### Prometheus Configuration

- **Image:** `prom/prometheus:v2.54.1`
- **Scrape interval:** 15 seconds
- **Target:** `devopsflow.default.svc.cluster.local:8080/actuator/prometheus`
- **Retention:** 24 hours
- **Storage:** `emptyDir` (1Gi limit, ephemeral)
- **Resources:** Requests 128Mi/100m, Limits 512Mi/500m
- **Security:** Non-root (UID 65534), no privilege escalation
- **Probes:** Readiness `/-/ready` (5s), Liveness `/-/healthy` (10s)
- **Service:** ClusterIP on port 9090

### Grafana Configuration

- **Image:** `grafana/grafana:11.1.0`
- **Data Source:** Prometheus at `http://prometheus.monitoring.svc.cluster.local:9090`
- **Authentication:** Admin credentials in Kubernetes Secret (never in Git)
- **Dashboard:** Provisioned via ConfigMaps (`DevOpsFlow Application Monitoring`)
- **Resources:** Requests 64Mi/100m, Limits 256Mi/200m
- **Security:** Non-root (UID 472), no privilege escalation
- **Service:** ClusterIP on port 3000

### Deploy Monitoring

**Prerequisites:**
- Kind cluster `devopsflow` running
- DevOpsFlow application deployed
- `kubectl` context set to `kind-devopsflow`

**Deploy:**
```powershell
# Apply monitoring manifests
kubectl apply -f k8s/monitoring/

# Verify
kubectl get pods -n monitoring
kubectl rollout status -n monitoring deployment/prometheus --timeout=180s
kubectl rollout status -n monitoring deployment/grafana --timeout=180s
```

**Access via Port-Forward:**
```powershell
# Prometheus (port 9090)
kubectl port-forward -n monitoring svc/prometheus 9090:9090

# Grafana (port 3000)
kubectl port-forward -n monitoring svc/grafana 3000:3000
```

- Prometheus UI: http://localhost:9090
- Grafana UI: http://localhost:3000 (admin / <password from Secret>)

### Dashboard Panels

| Panel | Metric | Type |
|-------|--------|------|
| Application Availability | `up{job="devopsflow"}` | Stat |
| JVM Heap Memory | `jvm_memory_used_bytes{area="heap"}` | Timeseries |
| JVM Non-Heap Memory | `jvm_memory_used_bytes{area="nonheap"}` | Timeseries |
| Process CPU Usage | `process_cpu_usage` | Gauge |
| HTTP Request Rate (5m) | `rate(http_server_requests_seconds_count[5m])` | Timeseries |
| HTTP p95 Latency (5m) | `histogram_quantile(0.95, sum by (le) (rate(http_server_requests_seconds_bucket[5m])))` | Timeseries |
| Process Uptime | `process_uptime_seconds` | Stat |

### Resource Limits

| Component | Requests | Limits |
|-----------|----------|--------|
| Prometheus | 128Mi / 100m | 512Mi / 500m |
| Grafana | 64Mi / 100m | 256Mi / 200m |
| DevOpsFlow | 256Mi / 100m | 512Mi / 500m |

### Security Notes

- Grafana credentials stored in Kubernetes Secret (`grafana-credentials`), **never in Git**
- All containers run as non-root (Prometheus: 65534, Grafana: 472, App: 1001)
- No NodePort, Ingress, or external exposure
- Only necessary Actuator endpoints exposed (health, info, prometheus)

### Limitations

⚠️ **This is a local Kind learning environment:**
- `emptyDir` storage is ephemeral (lost on pod restart)
- Monitors application/JVM metrics only (no node/container infrastructure metrics)
- No Alertmanager, no alerting rules
- Single-node Kind cluster (no HA)
- No TLS/Ingress for Prometheus/Grafana
- Not production-grade

### Local Access Commands

```powershell
# Prometheus
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# http://localhost:9090

# Grafana
kubectl port-forward -n monitoring svc/grafana 3000:3000
# http://localhost:3000 (admin / <password from Secret>)
```

### Resource Usage (8GB Laptop)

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