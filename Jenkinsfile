pipeline {
    agent any

    triggers {
        githubPush()
    }

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        ECR_REPOSITORY = 'demo-docker/docker-repo'
        AWS_CREDENTIALS_ID = 'aws-2'
        ARGOCD_CREDENTIALS_ID = 'argocd-auth-token'
        ARGOCD_APP_NAME = 'calcify-ai'
        AWS_ACCOUNT_ID = '011877214278'
        AWS_REGION = 'ap-south-1'
        ARGOCD_SERVER='13.203.203.54:30580'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.IMAGE_TAG = env.BUILD_NUMBER
                }
            }
        }

        stage('Backend checks') {
            steps {
                dir('backend') {
                    sh 'python3 -m compileall -q .'
                }
            }
        }

        stage('Build and push images') {
            steps {
                withCredentials([[
                    $class: 'AmazonWebServicesCredentialsBinding',
                    credentialsId: "${AWS_CREDENTIALS_ID}"
                ]]) {
                    sh '''
                        set -eu
                        export DOCKER_BUILDKIT=1
                        : "${AWS_ACCOUNT_ID:?Set AWS_ACCOUNT_ID in Jenkins environment}"
                        : "${AWS_REGION:?Set AWS_REGION in Jenkins environment}"

                        ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
                        BACKEND_IMAGE="${ECR_REGISTRY}/${ECR_REPOSITORY}:backend-${IMAGE_TAG}"
                        FRONTEND_IMAGE="${ECR_REGISTRY}/${ECR_REPOSITORY}:frontend-${IMAGE_TAG}"

                        aws ecr describe-repositories \
                            --repository-names "${ECR_REPOSITORY}" \
                            --region "${AWS_REGION}" >/dev/null

                        aws ecr get-login-password --region "${AWS_REGION}" |
                            docker login --username AWS --password-stdin "${ECR_REGISTRY}"

                        docker build -t "${BACKEND_IMAGE}" ./backend
                        docker build -t "${FRONTEND_IMAGE}" ./frontend

                        docker push "${BACKEND_IMAGE}" &
                        BACKEND_PUSH_PID=$!
                        docker push "${FRONTEND_IMAGE}" &
                        FRONTEND_PUSH_PID=$!

                        if wait "${BACKEND_PUSH_PID}"; then
                            BACKEND_PUSH_STATUS=0
                        else
                            BACKEND_PUSH_STATUS=$?
                        fi
                        if wait "${FRONTEND_PUSH_PID}"; then
                            FRONTEND_PUSH_STATUS=0
                        else
                            FRONTEND_PUSH_STATUS=$?
                        fi

                        if [ "${BACKEND_PUSH_STATUS}" -ne 0 ] || [ "${FRONTEND_PUSH_STATUS}" -ne 0 ]; then
                            exit 1
                        fi
                    '''
                }
            }
        }

        stage('Deploy through Argo CD') {
            steps {
                withCredentials([string(
                    credentialsId: "${ARGOCD_CREDENTIALS_ID}",
                    variable: 'ARGOCD_AUTH_TOKEN'
                )]) {
                    sh '''
                        set -eu
                        : "${AWS_ACCOUNT_ID:?Set AWS_ACCOUNT_ID in Jenkins environment}"
                        : "${AWS_REGION:?Set AWS_REGION in Jenkins environment}"
                        : "${ARGOCD_SERVER:?Set ARGOCD_SERVER in Jenkins environment}"
                        : "${ARGOCD_AUTH_TOKEN:?Set the Jenkins Argo CD token credential}"

                        ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
                        argocd_cli() {
                            argocd --server "${ARGOCD_SERVER}" --insecure "$@"
                        }

                        argocd_cli app create "${ARGOCD_APP_NAME}" \
                            --upsert \
                            --file k8s/argocd-application.yaml
                        argocd_cli app set "${ARGOCD_APP_NAME}" \
                            --kustomize-image "calcify-ai/backend=${ECR_REGISTRY}/${ECR_REPOSITORY}:backend-${IMAGE_TAG}" \
                            --kustomize-image "calcify-ai/frontend=${ECR_REGISTRY}/${ECR_REPOSITORY}:frontend-${IMAGE_TAG}"
                        argocd_cli app sync "${ARGOCD_APP_NAME}"
                        argocd_cli app wait "${ARGOCD_APP_NAME}" --sync --health --timeout 300
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'CI build and Argo CD deployment completed successfully.'
        }
        failure {
            echo 'CI build or Argo CD deployment failed. Review the stage logs.'
        }
    }
}
