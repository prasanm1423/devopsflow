# =============================================================================
# DevOpsFlow - Multi-stage Docker Build
# =============================================================================
# This Dockerfile uses a multi-stage build:
# 1. Build stage: Uses Maven + JDK to compile and package the application
# 2. Runtime stage: Uses only JRE (smaller, more secure) to run the app
# =============================================================================

# =============================================================================
# BUILD STAGE
# =============================================================================
# Use Maven 3.9.9 with Eclipse Temurin JDK 21 (matches pom.xml java.version)
# This image has both Maven and the full JDK needed to compile Java code
FROM maven:3.9.9-eclipse-temurin-21 AS builder

# Set working directory inside the container
WORKDIR /app

# Copy Maven wrapper files first (these rarely change)
# This layer will be cached if only source code changes
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./

# Download maven-wrapper.jar (not included in maven base image)
RUN mkdir -p .mvn/wrapper && \
    wget -q -O .mvn/wrapper/maven-wrapper.jar \
    "https://repo.maven.apache.org/maven2/org/apache/maven/wrapper/maven-wrapper/3.3.1/maven-wrapper-3.3.1.jar"

# Download all dependencies offline
# Use absolute path for MAVEN_HOME and multiModuleProjectDirectory to avoid resolution issues in Docker
# This creates a cached layer - if pom.xml doesn't change, Docker reuses this layer
# -B = batch mode (non-interactive)
RUN MAVEN_HOME="/app" ./mvnw dependency:go-offline -B -Dmaven.multiModuleProjectDirectory="/app"

# Copy source code
COPY src/ src/

# Build the application JAR
# Set MAVEN_HOME to use project's wrapper (not system Maven)
# -DskipTests = we already ran tests locally; skip in Docker build for speed
# -B = batch mode
RUN MAVEN_HOME="/app" ./mvnw package -DskipTests -B -Dmaven.multiModuleProjectDirectory="/app"

# =============================================================================
# RUNTIME STAGE
# =============================================================================
# Use Eclipse Temurin JRE 21 on Alpine Linux
# - JRE only (no compiler), much smaller than JDK
# - Alpine Linux = minimal Linux (~5MB base)
# - Total image ~40MB vs ~400MB for JDK image
FROM eclipse-temurin:21-jre-alpine AS runtime

# Create a non-root user and group for security
# UID 1001, GID 1001 - standard non-root IDs
# -S = system user (no login shell)
# Running as non-root prevents container escape vulnerabilities
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup

# Set working directory
WORKDIR /app

# Copy the built JAR from the build stage
# The JAR name matches pom.xml: artifactId-version.jar
COPY --from=builder /app/target/devopsflow-1.0.0.jar app.jar

# Change ownership of the JAR to our non-root user
RUN chown appuser:appgroup app.jar

# Switch to non-root user
# All subsequent commands (including the application) run as appuser
USER appuser

# Expose port 8080 (documentation only - doesn't actually open the port)
# The application listens on this port inside the container
EXPOSE 8080

# Health check using wget (available in Alpine-based eclipse-temurin)
# --interval=30s    : Check every 30 seconds
# --timeout=3s      : Fail if check takes longer than 3 seconds
# --start-period=10s: Wait 10 seconds before first check (app startup time)
# --retries=3       : Mark unhealthy after 3 consecutive failures
# The check calls Spring Boot Actuator's health endpoint
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:8080/actuator/health || exit 1

# Entry point: run the Spring Boot application
# java -jar app.jar starts the embedded Tomcat server
ENTRYPOINT ["java", "-jar", "app.jar"]