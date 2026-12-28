# Jenkins and Argo CD deployment

The deployment flow is:

1. A push to `main` triggers the Jenkins pipeline through the GitHub webhook.
2. Jenkins runs the frontend lint/build checks and backend syntax check.
3. Jenkins builds and pushes both images to the `demo-docker/docker-repo` ECR
   repository, tagged `backend-<build-number>` and `frontend-<build-number>`.
4. Jenkins sets those image overrides on the Argo CD application and syncs it.
   Argo CD also has automated sync and self-healing enabled.

## One-time setup

- Configure the Jenkins pipeline job from this repository's `Jenkinsfile`.
  Install the Git, Pipeline, GitHub, AWS Credentials, and Credentials Binding
  plugins. Configure a GitHub push webhook to the Jenkins endpoint.
- Ensure the Jenkins agent has Docker (with daemon access), AWS CLI, Argo CD CLI,
  Node.js/npm, and Python 3 installed.
- Keep the AWS credential with ID `aws-2` in Jenkins Credentials.
  The Jenkinsfile's `AWS_ACCOUNT_ID`, `AWS_REGION`, and `ARGOCD_SERVER` must
  point to the account, `ap-south-1`, and Argo CD endpoint you intend to use.
  Do not put access keys or tokens in these values.
- Use the existing ECR repository `demo-docker/docker-repo` in `ap-south-1`.
  `scripts/setup-ecr.sh` checks for or creates that repository using the AWS
  credential available in the caller's environment.
- Add the Argo CD API token to Jenkins as a **Secret text** credential with ID
  `argocd-auth-token`. Its Argo CD account must be allowed to create/update the
  `calcify-ai` Application and sync it.
- Ensure the EKS worker role can pull from that ECR repository and that the
  repository configured in `k8s/argocd-application.yaml` is accessible to Argo
  CD. If the repository is private, configure its read-only repository credential
  in Argo CD.
- Provision the `backend-secrets` Kubernetes Secret through an approved secret
  manager before expecting the backend deployment to become healthy. The
  placeholder in `backend-secret.yaml` is intentionally not part of the Argo CD
  application resources and must not be used as a real key.

After setup, commits to `main` drive build, image publication, and Argo CD sync;
no credentials are needed in the repository or in the commit.
