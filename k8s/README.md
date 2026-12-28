# Jenkins and Argo CD deployment

The deployment flow is:

1. A push to `main` triggers the Jenkins pipeline through the GitHub webhook.
2. Jenkins runs the frontend lint/build checks and backend syntax check.
3. Jenkins builds and pushes both images to ECR using the Jenkins build number
   as an immutable tag.
4. Jenkins sets those image overrides on the Argo CD application and syncs it.
   Argo CD also has automated sync and self-healing enabled.

## One-time setup

- Configure the Jenkins pipeline job from this repository's `jenkins/jenkinsfile`.
  Install the Git, Pipeline, GitHub, AWS Credentials, and Credentials Binding
  plugins. Configure a GitHub push webhook to the Jenkins endpoint.
- Ensure the Jenkins agent has Docker (with daemon access), AWS CLI, Argo CD CLI,
  Node.js/npm, and Python 3 installed.
- Keep the AWS credential with ID `aws-credentials` in Jenkins Credentials.
  Configure `AWS_ACCOUNT_ID`, `AWS_REGION`, and `ARGOCD_SERVER` as Jenkins
  environment variables. Do not put access keys or tokens in these variables.
- Create the ECR repositories `calcify-ai/backend` and `calcify-ai/frontend`
  once. `scripts/setup-ecr.sh` can create them using the AWS credential available
  in the caller's environment and the two AWS environment variables above.
- Add the Argo CD API token to Jenkins as a **Secret text** credential with ID
  `argocd-auth-token`. Its Argo CD account must be allowed to create/update the
  `calcify-ai` Application and sync it.
- Ensure the EKS worker role can pull from those ECR repositories and that the
  repository configured in `k8s/argocd-application.yaml` is accessible to Argo
  CD. If the repository is private, configure its read-only repository credential
  in Argo CD.
- Provision the `backend-secrets` Kubernetes Secret through an approved secret
  manager before expecting the backend deployment to become healthy. The
  placeholder in `backend-secret.yaml` is intentionally not part of the Argo CD
  application resources and must not be used as a real key.

After setup, commits to `main` drive build, image publication, and Argo CD sync;
no credentials are needed in the repository or in the commit.
