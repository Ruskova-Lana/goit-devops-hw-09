// CI/CD для Django-застосунку:
//   1. Kaniko збирає образ із Dockerfile репозиторію застосунку;
//   2. пушить його в Amazon ECR;
//   3. тег образу оновлюється в charts/django-app/values.yaml GitOps-репозиторію (main);
//   4. далі Argo CD сам підхоплює коміт і оновлює кластер.
//
// Змінні APP_REPO_*, GITOPS_REPO_*, ECR_REPOSITORY_URL задає Terraform
// через Jenkins Configuration as Code (modules/jenkins/values.yaml).
pipeline {
    agent {
        kubernetes {
            defaultContainer 'jnlp'
            yaml '''
apiVersion: v1
kind: Pod
spec:
  serviceAccountName: jenkins-agent   # IAM-роль (IRSA) з правом push в ECR
  containers:
    - name: kaniko
      image: gcr.io/kaniko-project/executor:v1.24.0-debug
      command: ["/busybox/cat"]
      tty: true
      resources:
        requests:
          cpu: 250m
          memory: 512Mi
        limits:
          cpu: "1"
          memory: 1536Mi
    - name: git
      image: alpine/git:v2.54.1
      command: ["cat"]
      tty: true
      resources:
        requests:
          cpu: 50m
          memory: 64Mi
        limits:
          cpu: 200m
          memory: 256Mi
'''
        }
    }

    options {
        // Jenkinsfile і код застосунку — в різних репозиторіях, checkout робимо явно
        skipDefaultCheckout()
        disableConcurrentBuilds()
        timeout(time: 30, unit: 'MINUTES')
    }

    environment {
        VALUES_FILE = 'charts/django-app/values.yaml'
    }

    stages {
        stage('Checkout') {
            steps {
                dir('app') {
                    script {
                        def scmVars = git(url: env.APP_REPO_URL, branch: env.APP_REPO_BRANCH)
                        // Унікальний тег: номер збірки + коміт застосунку
                        env.IMAGE_TAG = "${env.BUILD_NUMBER}-${scmVars.GIT_COMMIT.take(7)}"
                    }
                }
                echo "Образ: ${env.ECR_REPOSITORY_URL}:${env.IMAGE_TAG}"
            }
        }

        stage('Build & push to ECR') {
            steps {
                container(name: 'kaniko', shell: '/busybox/sh') {
                    sh '''#!/busybox/sh
                        set -eu
                        # Логін в ECR через IAM-роль пода, без збережених паролів
                        mkdir -p /kaniko/.docker
                        REGISTRY="${ECR_REPOSITORY_URL%%/*}"
                        printf '{"credHelpers":{"%s":"ecr-login"}}' "$REGISTRY" > /kaniko/.docker/config.json

                        /kaniko/executor \
                          --context "dir://${WORKSPACE}/app" \
                          --dockerfile "${WORKSPACE}/app/Dockerfile" \
                          --destination "${ECR_REPOSITORY_URL}:${IMAGE_TAG}"
                    '''
                }
            }
        }

        stage('Update Helm chart') {
            steps {
                container('git') {
                    withCredentials([usernamePassword(
                        credentialsId: 'github-token',
                        usernameVariable: 'GIT_USER',
                        passwordVariable: 'GIT_TOKEN'
                    )]) {
                        sh '''
                            set -eu
                            # Токен береться зі змінних середовища і не потрапляє в URL чи .git/config
                            git config --global credential.helper '!f() { echo "username=$GIT_USER"; echo "password=$GIT_TOKEN"; }; f'
                            git config --global user.name  "jenkins"
                            git config --global user.email "jenkins@localhost"

                            rm -rf gitops
                            git clone --branch "$GITOPS_REPO_BRANCH" "$GITOPS_REPO_URL" gitops
                            cd gitops

                            # Міняємо лише tag у верхньорівневому блоці image:
                            sed -i "/^image:/,/^[^[:space:]#]/ s|^  tag:.*|  tag: '${IMAGE_TAG}'|" "$VALUES_FILE"
                            grep -q "^  tag: '${IMAGE_TAG}'" "$VALUES_FILE"

                            git add "$VALUES_FILE"
                            git commit -m "ci: update django-app image tag to ${IMAGE_TAG}"

                            # Якщо хтось встиг запушити раніше — підтягуємо зміни і пробуємо ще
                            for attempt in 1 2 3; do
                                if git push origin "HEAD:$GITOPS_REPO_BRANCH"; then exit 0; fi
                                git pull --rebase origin "$GITOPS_REPO_BRANCH"
                            done
                            echo "Не вдалося запушити зміни" >&2
                            exit 1
                        '''
                    }
                }
            }
        }
    }

    post {
        success {
            echo "Тег ${env.IMAGE_TAG} у Git. Argo CD синхронізує кластер протягом кількох хвилин."
        }
    }
}
