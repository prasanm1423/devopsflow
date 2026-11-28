/**
 * DevOpsFlow - Jenkins Declarative Pipeline
 *
 * Stages:
 * 1. Checkout - Clone source code into Jenkins workspace
 * 2. Build and Test - Run Maven Wrapper to compile and test
 * 3. Build Docker Image - Build Docker image using project Dockerfile
 *
 * Requirements:
 * - Jenkins agent must have: Java 21, Maven Wrapper, Docker CLI
 * - Host Docker daemon must be accessible (Docker Desktop on Windows)
 * - Pipeline triggered manually
 */

pipeline {
    agent any

    options {
        // Timeout after 30 minutes if pipeline hangs
        timeout(time: 30, unit: 'MINUTES')
        // Disable concurrent builds to avoid port conflicts
        disableConcurrentBuilds()
    }

    environment {
        // Image tag will be calculated in Build Docker Image stage
        // after checkout so we have access to GIT_COMMIT
        IMAGE_NAME = "devopsflow"
    }

    stages {
        stage('Checkout') {
            steps {
                // Checkout source code from Git
                // In a real Jenkins job, this uses the SCM configuration
                // For Pipeline script from SCM, this clones the repository
                checkout scm
            }
        }

        stage('Build and Test') {
            steps {
                // Make Maven Wrapper executable (in case permissions lost)
                sh 'chmod +x ./mvnw'

                // Run Maven clean test
                // -B = batch mode (non-interactive, no progress bars)
                // Tests are NOT skipped - pipeline fails if any test fails
                sh './mvnw clean test -B'
            }
            post {
                always {
                    // Archive JUnit test reports for Jenkins UI
                    junit '**/target/surefire-reports/*.xml'
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                script {
                    // Calculate tag after checkout - we now have GIT_COMMIT
                    // Format: devopsflow-<branch>-<short-commit>
                    def branch = env.BRANCH_NAME ?: 'local'
                    def shortCommit = env.GIT_COMMIT?.take(7) ?: 'nosha'
                    def tag = "${env.IMAGE_NAME}-${branch.replace('/', '-')}-${shortCommit}"

                    // Build Docker image using project Dockerfile
                    sh "docker build -t ${tag} ."

                    // Also tag as latest for easy local reference
                    sh "docker tag ${tag} ${env.IMAGE_NAME}:latest"

                    // Save tag for post actions
                    env.BUILT_IMAGE_TAG = tag
                }
            }
        }
    }

    post {
        success {
            echo "✅ Pipeline completed successfully!"
            echo "Built image: \${BUILT_IMAGE_TAG}"
        }
        failure {
            echo "❌ Pipeline failed!"
        }
        always {
            // Clean up dangling images from this build only
            // (images with no tag, created during this build)
            sh 'docker image prune -f --filter "until=24h" || true'
        }
    }
}