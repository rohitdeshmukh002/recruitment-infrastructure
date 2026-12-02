
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }

    environment {
        AWS_REGION     = 'ap-south-1'
        AWS_ACCOUNT_ID = '034971967372'
        ECR_REGISTRY   = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

        BACKEND_IMAGE  = "${ECR_REGISTRY}/recruitment-backend"
        FRONTEND_IMAGE = "${ECR_REGISTRY}/recruitment-frontend"
        GATEWAY_IMAGE  = "${ECR_REGISTRY}/recruitment-gateway"

        IMAGE_TAG = "${BUILD_NUMBER}"

        // Configure these in Jenkins before running the pipeline.
        SONAR_HOST_URL = 'http://SONARQUBE_SERVER:9000'
        GITOPS_REPO    = 'git@github.com:YOUR_ORG/YOUR_GITOPS_REPO.git'
        GITOPS_BRANCH  = 'main'
        GITOPS_VALUES  = 'charts/recruitment/values.yaml'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Secret Scan - Gitleaks') {
            steps {
                sh '''
                    docker run --rm \
                      -v "$WORKSPACE:/workspace" \
                      zricethezav/gitleaks:latest \
                      detect --source=/workspace \
                      --redact --exit-code 1
                '''
            }
        }

        stage('SAST - SonarQube') {
            steps {
                withCredentials([
                    string(
                        credentialsId: 'sonarqube-token',
                        variable: 'SONAR_TOKEN'
                    )
                ]) {
                    sh '''
                        docker run --rm \
                          -e SONAR_HOST_URL="$SONAR_HOST_URL" \
                          -e SONAR_TOKEN="$SONAR_TOKEN" \
                          -v "$WORKSPACE:/usr/src" \
                          sonarsource/sonar-scanner-cli:latest \
                          -Dsonar.projectKey=recruitment-platform \
                          -Dsonar.projectName=recruitment-platform \
                          -Dsonar.sources=recruitment-backend,recruitment-frontend
                    '''
                }
            }
        }

        stage('Dependency and Filesystem Scan - Trivy') {
            steps {
                sh '''
                    docker run --rm \
                      -v "$WORKSPACE:/workspace" \
                      aquasec/trivy:latest \
                      fs --scanners vuln,secret \
                      --exit-code 1 \
                      /workspace
                '''
            }
        }

        stage('Backend Tests') {
            steps {
                dir('recruitment-backend') {
                    sh '''
                        docker run --rm \
                          -v "$PWD:/app" \
                          -w /app \
                          python:3.12-slim \
                          sh -c "pip install -r requirements.txt pytest && pytest"
                    '''
                }
            }
        }

        stage('Frontend Build and Tests') {
            steps {
                dir('recruitment-frontend') {
                    sh '''
                        docker run --rm \
                          -v "$PWD:/app" \
                          -w /app \
                          node:22-alpine \
                          sh -c "npm ci && npm test -- --watch=false && npm run build"
                    '''
                }
            }
        }

        stage('Terraform Validation') {
            steps {
                sh '''
                    docker run --rm \
                      -v "$WORKSPACE:/workspace" \
                      -w /workspace/recruitment-infrastructure/terraform \
                      hashicorp/terraform:1.14 \
                      fmt -check -recursive
                '''

                sh '''
                    docker run --rm \
                      -v "$WORKSPACE:/workspace" \
                      -w /workspace/recruitment-infrastructure/terraform/environments/dev \
                      hashicorp/terraform:1.14 \
                      init -backend=false

                    docker run --rm \
                      -v "$WORKSPACE:/workspace" \
                      -w /workspace/recruitment-infrastructure/terraform/environments/dev \
                      hashicorp/terraform:1.14 \
                      validate
                '''
            }
        }

        stage('Infrastructure Security - Checkov') {
            steps {
                sh '''
                    docker run --rm \
                      -v "$WORKSPACE:/workspace" \
                      bridgecrew/checkov:latest \
                      -d /workspace/recruitment-infrastructure/terraform
                '''
            }
        }

        stage('Build Docker Images') {
            steps {
                sh '''
                    docker build \
                      -t "$BACKEND_IMAGE:$IMAGE_TAG" \
                      -f recruitment-backend/Dockerfile \
                      recruitment-backend

                    docker build \
                      -t "$GATEWAY_IMAGE:$IMAGE_TAG" \
                      -f recruitment-backend/gateway/Dockerfile \
                      recruitment-backend/gateway

                    docker build \
                      -t "$FRONTEND_IMAGE:$IMAGE_TAG" \
                      -f recruitment-frontend/Dockerfile \
                      recruitment-frontend
                '''
            }
        }

        stage('Container Image Scan - Trivy') {
            steps {
                sh '''
                    for IMAGE in \
                      "$BACKEND_IMAGE:$IMAGE_TAG" \
                      "$GATEWAY_IMAGE:$IMAGE_TAG" \
                      "$FRONTEND_IMAGE:$IMAGE_TAG"
                    do
                      docker run --rm \
                        -v /var/run/docker.sock:/var/run/docker.sock \
                        aquasec/trivy:latest \
                        image --exit-code 1 \
                        --severity HIGH,CRITICAL \
                        "$IMAGE"
                    done
                '''
            }
        }

        stage('Push Images to ECR') {
            when {
                branch 'main'
            }

            steps {
                sh '''
                    aws ecr get-login-password \
                      --region "$AWS_REGION" |
                    docker login \
                      --username AWS \
                      --password-stdin "$ECR_REGISTRY"

                    docker push "$BACKEND_IMAGE:$IMAGE_TAG"
                    docker push "$GATEWAY_IMAGE:$IMAGE_TAG"
                    docker push "$FRONTEND_IMAGE:$IMAGE_TAG"
                '''
            }
        }

        stage('Update GitOps Repository') {
            when {
                branch 'main'
            }

            steps {
                sshagent(credentials: ['gitops-ssh']) {
                    sh '''
                        rm -rf /tmp/recruitment-gitops

                        git clone \
                          --branch "$GITOPS_BRANCH" \
                          "$GITOPS_REPO" \
                          /tmp/recruitment-gitops

                        cd /tmp/recruitment-gitops

                        test -f "$GITOPS_VALUES"

                        docker run --rm \
                          -e BACKEND_IMAGE="$BACKEND_IMAGE" \
                          -e FRONTEND_IMAGE="$FRONTEND_IMAGE" \
                          -e GATEWAY_IMAGE="$GATEWAY_IMAGE" \
                          -e IMAGE_TAG="$IMAGE_TAG" \
                          -v "$PWD:/workdir" \
                          -w /workdir \
                          mikefarah/yq:4 \
                          -i '
                            .backend.image.repository = strenv(BACKEND_IMAGE) |
                            .backend.image.tag = strenv(IMAGE_TAG) |
                            .frontend.image.repository = strenv(FRONTEND_IMAGE) |
                            .frontend.image.tag = strenv(IMAGE_TAG) |
                            .gateway.image.repository = strenv(GATEWAY_IMAGE) |
                            .gateway.image.tag = strenv(IMAGE_TAG)
                          ' "$GITOPS_VALUES"

                        git config user.name "Jenkins CI"
                        git config user.email "jenkins@example.com"

                        git add "$GITOPS_VALUES"

                        if ! git diff --cached --quiet; then
                            git commit -m "Deploy recruitment platform build $IMAGE_TAG"
                            git push origin "$GITOPS_BRANCH"
                        fi
                    '''
                }
            }
        }
    }

    post {
        always {
            sh '''
                docker image prune -f || true
            '''
        }

        success {
            echo 'CI pipeline completed successfully.'
        }

        failure {
            echo 'Pipeline failed. Check the failed stage logs.'
        }
    }
}
