# CI/CD: Jenkins + Helm + Terraform + Argo CD

Terraform розгортає в AWS (`us-west-2`) кластер EKS з Jenkins і Argo CD. Після коміту в репозиторій
Django-застосунку новий образ збирається, потрапляє в ECR і розгортається в кластері без ручних дій.

## Схема CI/CD

```
 goit-devops-hw-04 (код Django + Dockerfile, гілка lesson-4)
        │  Jenkins перевіряє зміни кожні 5 хв
        ▼
 Jenkins → тимчасовий под-агент у Kubernetes (jnlp + kaniko + git)
        │
        ├─ 1. Checkout              клонує код застосунку
        ├─ 2. Build & push to ECR   Kaniko збирає образ  ──►  Amazon ECR  (тег <№ збірки>-<коміт>)
        └─ 3. Update Helm chart     комітить новий тег   ──►  goit-devops-hw-09, main
                                                              charts/django-app/values.yaml
                                                                     │  Argo CD перевіряє Git щохвилини
                                                                     ▼
                                              Argo CD Application → автосинхронізація → EKS
```

Використовуються два репозиторії:

| Репозиторій | Що в ньому | Хто змінює |
|---|---|---|
| `goit-devops-hw-04`, гілка `lesson-4` | Код Django, `Dockerfile` | Розробник |
| `goit-devops-hw-09`, гілка `main` (цей) | Terraform, `Jenkinsfile`, Helm-чарт | Розробник і Jenkins (лише тег образу) |

Jenkins стежить тільки за репозиторієм застосунку, тому його власний коміт з тегом не запускає нову збірку.

## Структура проєкту

```
├── main.tf                  # Провайдери і підключення модулів
├── backend.tf               # Бекенд для стейтів (S3 + DynamoDB), версії провайдерів
├── variables.tf             # Регіон, репозиторії, GitHub-токен, дозволені CIDR
├── outputs.tf               # Адреси та паролі Jenkins і Argo CD, ECR, EKS
├── terraform.tfvars.example # Приклад значень
├── Jenkinsfile              # Pipeline: Kaniko → ECR → оновлення тегу в Git
│
├── modules/
│   ├── s3-backend/          # S3-бакет і DynamoDB-таблиця
│   ├── vpc/                 # VPC, підмережі, IGW, NAT, маршрути
│   ├── ecr/                 # ECR-репозиторій
│   ├── eks/                 # Кластер, вузли, OIDC-провайдер, metrics-server
│   │   └── aws_ebs_csi_driver.tf  # EBS CSI driver (диск для Jenkins)
│   ├── jenkins/             # Helm release Jenkins, IAM-роль агентів, StorageClass
│   │   └── values.yaml      # Плагіни, credentials і pipeline job (JCasC)
│   └── argo_cd/
│       ├── argo_cd.tf       # Helm release Argo CD і release з applications
│       ├── values.yaml      # Конфігурація Argo CD
│       └── charts/          # Чарт, що створює Application і repository
│
└── charts/django-app/       # Helm-чарт застосунку, за ним стежить Argo CD
```

## Передумови

- Terraform `>= 1.5`, AWS CLI v2, kubectl;
- `aws configure` з правами на S3, DynamoDB, EC2/VPC, ECR, EKS, IAM;
- цей проєкт запушений у гілку `main` репозиторію `goit-devops-hw-09`. Jenkins бере звідти `Jenkinsfile`,
  а Argo CD бере чарт;
- GitHub-токен: **Settings → Developer settings → Fine-grained tokens**, доступ до репозиторію
  `goit-devops-hw-09`, дозвіл **Contents: Read and write**. Гілка `main` не повинна бути захищена від прямого push.

Для інших репозиторіїв змініть `app_repo_url`, `app_repo_branch` і `gitops_repo_url` у `terraform.tfvars`.

## 1. Застосування Terraform

```bash
cp terraform.tfvars.example terraform.tfvars   # впишіть github_token
```

Файл `terraform.tfvars` є в `.gitignore`. Токен також можна передати через змінну середовища `TF_VAR_github_token`.

Бекенд посилається на бакет, який створює цей же проєкт, тому перший запуск складається з кількох кроків:

1. Закоментуйте блок `backend "s3" { ... }` у `backend.tf`.
2. Створіть інфраструктуру:

   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

3. Розкоментуйте блок `backend "s3"` і перенесіть стейт у S3:

   ```bash
   terraform init -migrate-state
   ```

> Назва S3-бакета глобально унікальна. Якщо `goit-devops-lesson-9-tfstate` зайнята, замініть її в `main.tf` і `backend.tf`.

Доступ до кластера:

```bash
aws eks update-kubeconfig --region us-west-2 --name lesson-9-eks
kubectl get nodes
kubectl get pods -A
```

## 2. Перевірка Jenkins job

```bash
terraform output -raw jenkins_url
terraform output -raw jenkins_admin_password   # логін: admin
```

1. Відкрийте Jenkins і увійдіть. DNS-ім'я LoadBalancer починає працювати через кілька хвилин після створення.
2. Job **django-app-ci** уже створений через Configuration as Code. Перша збірка стартує сама протягом 5 хвилин
   або одразу після **Build Now**.
3. Дочекайтеся успішного завершення трьох етапів: `Checkout`, `Build & push to ECR`, `Update Helm chart`.

Перевірка результату:

```bash
# под-агент під час збірки
kubectl get pods -n jenkins -w

# новий образ в ECR
aws ecr describe-images --region us-west-2 --repository-name lesson-9-django-app \
  --query 'imageDetails[].imageTags' --output text
```

У гілці `main` цього репозиторію з'явиться коміт `ci: update django-app image tag to ...`.

## 3. Перевірка результату в Argo CD

```bash
terraform output -raw argocd_url
terraform output -raw argocd_admin_password    # логін: admin
```

Сертифікат самопідписаний, тому браузер покаже попередження.

1. Відкрийте застосунок **django-app**. Після першої збірки він має статуси `Synced` і `Healthy`.
2. У **History and rollback** видно синхронізацію з комітом від Jenkins.

Те саме через kubectl:

```bash
kubectl get application django-app -n argocd
kubectl get pods,svc,hpa -n django-app
kubectl get deployment django-app -n django-app -o jsonpath='{.spec.template.spec.containers[0].image}'
kubectl get svc django-app -n django-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

За останньою адресою (`http://<hostname>`) відкриється сторінка Django з написом `Connected to PostgreSQL: ...`.

> До першої збірки поди застосунку мають статус `ImagePullBackOff`. Це очікувано: образу в ECR ще немає.

### Перевірка всього ланцюжка

Змініть, наприклад, текст у `core/views.py` репозиторію `goit-devops-hw-04` і запуште в `lesson-4`.
Jenkins запустить збірку, оновить тег, а Argo CD розгорне нову версію.

## Як це влаштовано

- **Образ збирає Kaniko**, тому Docker daemon і привілейовані контейнери в кластері не потрібні.
- **Доступ до ECR дає IAM-роль** (IRSA), прив'язана до ServiceAccount `jenkins-agent`. Вона дозволяє push лише
  в один репозиторій. Статичних ключів AWS у Jenkins немає.
- **Jenkins налаштований кодом** (JCasC): credentials, змінні середовища і job описані в `modules/jenkins/values.yaml`.
- **Адресу ECR-репозиторію** Terraform передає в Application як параметр `image.repository`, тому ID акаунта AWS
  не зберігається в Git. Jenkins змінює лише `image.tag`.
- **Argo CD синхронізує автоматично**: `prune` видаляє з кластера те, що зникло з Git, а `selfHeal` скасовує ручні зміни.
- **Applications встановлюються окремим Helm-релізом**, бо CRD `Application` з'являється лише після встановлення Argo CD.

## Безпека

- Jenkins доступний через HTTP, а за замовчуванням Jenkins і Argo CD відкриті для всіх адрес. Обмежте доступ своєю IP-адресою:
  `admin_allowed_cidrs = ["<ваша IP>/32"]` у `terraform.tfvars`.
- GitHub-токен і паролі зберігаються у стейті Terraform. Бакет зі стейтом зашифрований і закритий для публічного доступу.
- Пароль БД і `DJANGO_SECRET_KEY` лежать у ConfigMap чарта, а дані PostgreSQL в `emptyDir`. Це підходить лише
  для навчального стенду.

## Можливі проблеми

| Симптом | Що перевірити |
|---|---|
| Job не знаходить `Jenkinsfile` | Проєкт запушений у `main`, токен має доступ до репозиторію |
| `403` на етапі `Update Helm chart` | Дозвіл токена **Contents: Read and write**, захист гілки `main` |
| Application у статусі `Unknown` | Для приватного репозиторію потрібно `gitops_repo_private = true` |
| `ImagePullBackOff` після збірки | Чи є в ECR тег, вказаний у `charts/django-app/values.yaml` |

## Видалення

1. Закоментуйте блок `backend "s3"` у `backend.tf`.
2. Поверніть стейт локально і видаліть ресурси:

   ```bash
   terraform init -migrate-state
   terraform destroy
   ```

Terraform спершу видаляє застосунок, Argo CD і Jenkins разом з їхніми LoadBalancer, а потім кластер і VPC.

> EKS, три вузли EC2, NAT Gateway і три LoadBalancer тарифікуються погодинно. Не залишайте інфраструктуру
> запущеною без потреби.
