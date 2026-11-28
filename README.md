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