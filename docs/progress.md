# DevOpsFlow - Phase 3 Progress Report

**Date:** 2026-11-28  
**Phase:** 3 - GitHub + Jenkins CI Pipeline  
**Status:** 🟡 PARTIALLY COMPLETED - Local verification done, Jenkins pipeline execution pending

---

## Summary

Implemented CI/CD pipeline with Git initialization, Jenkins setup, and declarative pipeline. Local build stages verified. Docker daemon connectivity from Jenkins container needs resolution on Windows. Actual Jenkins pipeline execution pending.

---

## Implementation Details

### Files Created/Modified

| File | Purpose | Status |
|------|---------|--------|
| `.gitignore` | Updated to include environment files | ✅ Committed |
| `Jenkinsfile` | Declarative pipeline: Checkout → Build/Test → Build Docker Image | ✅ Committed (global prune removed) |
| `Dockerfile.jenkins` | Custom Jenkins image with Docker CLI installed | ✅ Built |
| `README.md` | Added Jenkins architecture, setup, and pipeline explanation | ✅ Committed |

### Git Repository

```bash
git init
git add .
git commit -m "Initial commit: DevOpsFlow Spring Boot application with Docker and Jenkins pipeline"
# Commit: 9afc0fa (master branch)
# Latest commit: faf37e6 (removed global prune, updated docs)
```

**Files tracked (20 files):**
- Source code, Docker files, Jenkinsfile, documentation
- **NOT ignored:** Dockerfile, .dockerignore, Jenkinsfile, README.md, docs/progress.md
- **Ignored:** target/, .mvn/wrapper/maven-wrapper.jar, IDE files, .env files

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

### Jenkins Container
```bash
docker volume create jenkins_home
docker run -d --name jenkins \
  -p 8080:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v //var/run/docker.sock:/var/run/docker.sock \
  jenkins-docker:lts
```

| Component | Purpose |
|-----------|---------|
| `jenkins_home` volume | Persists Jenkins config, jobs, plugins |
| `-p 8080:8080` | Web UI access |
| `-p 50000:50000` | JNLP agent port |
| `//var/run/docker.sock` | **Windows path** to host Docker daemon socket |

### Docker Socket Access (Security)

**How it works on Windows:**
- Docker Desktop runs a Linux VM with the Docker daemon
- The socket is exposed via named pipe: `npipe:////./pipe/docker_engine`
- Mounting it into Jenkins container gives Jenkins **full Docker daemon access**

**Security implications:**
- ⚠️ **Full daemon access = root-equivalent on host**
- Any pipeline can run privileged containers, mount host paths
- **Acceptable for local dev only**
- **Production mitigations:**
  - Use dedicated build agents (not controller)
  - Rootless Docker / Podman
  - Restrict pipeline configuration permissions

**Windows-specific issue:** The named pipe mount requires specific syntax that may need adjustment.

---

## Jenkinsfile (Declarative Pipeline)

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
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build and Test') {
            steps {
                sh 'chmod +x ./mvnw'
                sh './mvnw clean test -B'
            }
            post {
                always {
                    junit '**/target/surefire-reports/*.xml'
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
        success { echo "✅ Pipeline completed! Image: ${BUILT_IMAGE_TAG}" }
        failure { echo "❌ Pipeline failed!" }
    }
}
```

**Key Features:**
- ✅ Tests NOT skipped (`-DskipTests` NOT used)
- ✅ Fails on test failure (exit code propagation)
- ✅ Tag calculated AFTER checkout (has GIT_COMMIT)
- ✅ Semantic tag: `devopsflow-<branch>-<short-commit>`
- ✅ JUnit reports archived for Jenkins UI
- ✅ No global docker image prune (removed per review)

---

## Verification Results

### ✅ COMPLETED - Local Verification

#### 1. Git Repository
```bash
git init && git add . && git commit -m "Initial commit..."
# ✅ 20 files committed, commit 9afc0fa
# ✅ Clean working tree (no uncommitted changes)
```

#### 2. Maven Tests (Build and Test Stage)
```bash
./mvnw clean test -B
```
```
Tests run: 4, Failures: 0, Errors: 0, Skipped: 0
BUILD SUCCESS
✅ PASS
```

#### 3. Docker Image Build (Build Docker Image Stage)
```bash
docker build -t devopsflow-test-pipeline .
```
```
✅ SUCCESS - Uses cached layers from Phase 2
Image: devopsflow-test-pipeline:latest
```

#### 4. Custom Jenkins Image
```bash
docker build -t jenkins-docker:lts -f Dockerfile.jenkins .
```
```
✅ SUCCESS - Includes Docker CLI
```

#### 5. Jenkins Container Startup
```bash
docker run -d --name jenkins -p 8080:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v //var/run/docker.sock:/var/run/docker.sock \
  jenkins-docker:lts
```
```
✅ Jenkins started on http://localhost:8080
✅ Initial admin password generated
✅ Docker CLI available inside container
```

### 🟡 PENDING - Jenkins Pipeline Execution

#### 6. Docker Daemon Connectivity from Jenkins
```bash
docker exec jenkins docker version
```
**Result:** ❌ NOT WORKING - Permission denied / Cannot connect to Docker daemon

**Issue:** On Windows, Docker Desktop uses named pipe `npipe:////./pipe/docker_engine` not Unix socket `/var/run/docker.sock`. The mount `-v //var/run/docker.sock:/var/run/docker.sock` doesn't work with Windows named pipes.

**Options to fix:**
1. Use Docker Desktop's "Expose daemon on tcp://localhost:2375" setting + `DOCKER_HOST=tcp://host.docker.internal:2375` in container
2. Use `docker run --privileged` with docker-in-docker (DinD) sidecar
3. Use Jenkins agent on host (not in container) for Docker builds
4. Use GitHub Actions / GitLab CI instead of local Jenkins

#### 7. Actual Jenkins Pipeline Run
**Status:** ❌ NOT EXECUTED

**Required steps to execute:**
1. Fix Docker daemon connectivity (see above)
2. Push local Git repo to GitHub/GitLab (required for Jenkins SCM checkout)
3. Create Pipeline job in Jenkins UI: "Pipeline script from SCM" → Git URL → `Jenkinsfile`
4. Click "Build Now"
5. Verify all 3 stages pass:
   - Checkout
   - Build and Test
   - Build Docker Image

---

## Making Local Repository Accessible to Jenkins (Without Public Push)

| Option | Description | Pros | Cons |
|--------|-------------|------|------|
| **GitHub Private Repo** | Push to private GitHub repo, use PAT/SSH | Standard, webhooks work | Requires GitHub account |
| **GitLab Self-Hosted** | Run GitLab locally, push there | Full control, local | More resources |
| **Gitea** | Lightweight Git server in Docker | Low resource, simple | Manual setup |
| **Local file:// protocol** | `checkout scm` with `file:///path/to/repo` | No remote needed | Jenkins must access host path |
| **SSH to host** | Jenkins clones via `ssh://user@host/path` | Works with local Git | SSH keys, network config |

**Recommended for local dev:** GitHub private repo (free) or Gitea in Docker.

---

## Documentation Updates

- **README.md**: Added Jenkins architecture diagram, setup instructions, pipeline explanation, security notes
- **docs/progress.md**: This file with actual results and pending items

---

## Image Details

```bash
docker images
REPOSITORY           TAG       IMAGE ID       SIZE
jenkins-docker       lts       a5758cb3ff62   ~1.2GB (Jenkins + Docker CLI)
devopsflow           latest    9b7ba1d0d568   85.3MB
devopsflow-test-pipeline latest  9b7ba1d0d568  85.3MB
```

---

## Commands Reference

```bash
# Git
git init && git add . && git commit -m "Initial commit"

# Jenkins custom image
docker build -t jenkins-docker:lts -f Dockerfile.jenkins .

# Run Jenkins (Docker socket issue on Windows)
docker volume create jenkins_home
docker run -d --name jenkins -p 8080:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v //var/run/docker.sock:/var/run/docker.sock \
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
- **Docker socket**: Windows uses named pipes, not Unix sockets - needs alternative approach
- **No webhooks/push** - manual trigger only per requirements
- **Actual pipeline NOT executed** - Docker connectivity issue blocks it

---

## Next Steps (Phase 4 - When Approved)

- [ ] Resolve Docker daemon connectivity from Jenkins container on Windows
- [ ] Push to GitHub repository (private)
- [ ] Configure GitHub webhook for auto-trigger
- [ ] Execute actual Jenkins pipeline with all 3 stages passing
- [ ] Add deployment stages (staging/production)
- [ ] Docker Hub / registry push
- [ ] Kubernetes manifests
- [ ] Monitoring/observability stack