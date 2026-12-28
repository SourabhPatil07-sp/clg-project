pipeline {
    agent any

    tools {
        nodejs 'NodeJS-20'
    }

    triggers {
        githubPush()
    }

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        ECR_REPOSITORY_PREFIX = 'demo-docker/docker-repo'
        AWS_CREDENTIALS_ID = 'aws-2'
        ARGOCD_CREDENTIALS_ID = 'argocd-auth-token'
        ARGOCD_APP_NAME = 'calcify-ai'
        AWS_ACCOUNT_ID = '011877214278'
        AWS_REGION = 'ap-south-1'
        ARGOCD_SERVER='13.232.90.140:31842'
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

        stage('Frontend checks') {
            steps {
                dir('frontend') {
                    sh 'npm ci'
                    sh 'npm run lint'
                    sh 'npm run build'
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
                        : "${AWS_ACCOUNT_ID:?Set AWS_ACCOUNT_ID in Jenkins environment}"
                        : "${AWS_REGION:?Set AWS_REGION in Jenkins environment}"

                        ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
                        BACKEND_IMAGE="${ECR_REGISTRY}/${ECR_REPOSITORY_PREFIX}/backend:${IMAGE_TAG}"
                        FRONTEND_IMAGE="${ECR_REGISTRY}/${ECR_REPOSITORY_PREFIX}/frontend:${IMAGE_TAG}"

                        aws ecr describe-repositories \
                            --repository-names "${ECR_REPOSITORY_PREFIX}/backend" \
                            --region "${AWS_REGION}" >/dev/null
                        aws ecr describe-repositories \
                            --repository-names "${ECR_REPOSITORY_PREFIX}/frontend" \
                            --region "${AWS_REGION}" >/dev/null

                        aws ecr get-login-password --region "${AWS_REGION}" |
                            docker login --username AWS --password-stdin "${ECR_REGISTRY}"

                        docker build -t "${BACKEND_IMAGE}" ./backend
                        docker build -t "${FRONTEND_IMAGE}" ./frontend
                        docker push "${BACKEND_IMAGE}"
                        docker push "${FRONTEND_IMAGE}"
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

                        ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
                        argocd login "${ARGOCD_SERVER}" --auth-token "${ARGOCD_AUTH_TOKEN}"
                        argocd app create "${ARGOCD_APP_NAME}" \
                            --upsert \
                            --file k8s/argocd-application.yaml
                        argocd app set "${ARGOCD_APP_NAME}" \
                            --kustomize-image "calcify-ai/backend=${ECR_REGISTRY}/calcify-ai/backend:${IMAGE_TAG}" \
                            --kustomize-image "calcify-ai/frontend=${ECR_REGISTRY}/calcify-ai/frontend:${IMAGE_TAG}"
                        argocd app sync "${ARGOCD_APP_NAME}"
                        argocd app wait "${ARGOCD_APP_NAME}" --sync --health --timeout 300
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
