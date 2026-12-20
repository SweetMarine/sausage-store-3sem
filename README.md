# Sausage Store

![image](https://user-images.githubusercontent.com/9394918/121517767-69db8a80-c9f8-11eb-835a-e98ca07fd995.png)

## Technologies used

* Frontend – TypeScript, Angular.
* Backend  – Java 16, Spring Boot, Spring Data.
* Backend-report – Go.
* Database – PostgreSQL, MongoDB.
* Secrets – HashiCorp Vault.
* Infrastructure – Terraform (Yandex Cloud), Checkov, Terratest, Ansible, Helm, ArgoCD, GitLab CI.

## Проект 3 семестра — ссылки для проверки

| Что | Ссылка |
|---|---|
| GitLab-проект (CI/CD, Terraform state) | https://cloud-services-engineer.gitlab.students-projects.ru/s25829852/sausage-store |
| Пайплайн `terraform` (checkov → plan → apply → terratest) | https://cloud-services-engineer.gitlab.students-projects.ru/s25829852/sausage-store/-/pipelines/24672 |
| Пайплайн `ansible` (Docker + Vault на vm-dev) | https://cloud-services-engineer.gitlab.students-projects.ru/s25829852/sausage-store/-/pipelines/24641 |
| Пайплайн `k8s` (образы в Docker Hub, чарт в Nexus) | https://cloud-services-engineer.gitlab.students-projects.ru/s25829852/sausage-store/-/pipelines/24644 |
| Terraform state | GitLab → Operate → Terraform states → `tfstate` |
| Vault (dev) | http://89.169.151.166:8200 |
| Helm-репозиторий Nexus | https://nexus.infra.students-projects.ru/repository/s25829852-helm/ |
| Приложение ArgoCD | `sausage-store-s25829852`, проект `s25829852`, https://argocd.infra.students-projects.ru/applications |
| Сайт | https://s25829852.2sem.students-projects.ru |

Этот GitHub-репозиторий — зеркало GitLab-проекта: пайплайны (`.gitlab-ci.yml`) выполняются в GitLab курса.

## Структура репозитория

```
├── .gitlab-ci.yml          # CI/CD: terraform / ansible / k8s
├── infra/                  # Terraform: VPC, Security Group, vm-dev, vm-prod
│   ├── .checkov.yml        # конфигурация checkov (soft-fail, custom policies)
│   ├── .terraformrc        # зеркало провайдеров Yandex Cloud
│   ├── custom_policies/    # custom-политика checkov (labels у ВМ)
│   └── test/               # terratest: доступность ВМ, Security Group у vm-prod
├── ansible/                # роли docker и vault, плейбук vault-playbook.yml
├── argocd/                 # пример Application для ArgoCD
├── backend/  backend-report/  frontend/
└── sausage-store-chart/    # Helm-чарт приложения
```

## CI/CD

Пайплайн запускается только вручную: **Build → Pipelines → Run pipeline**, переменная `OPERATION`:

| OPERATION   | Jobs |
|-------------|------|
| `terraform` | `security_scan` (checkov, не блокирует) → `plan` → `apply` (manual) → `terratest` (блокирует) → `destroy` (manual) |
| `ansible`   | `get-vm-address` (IP vm-dev из state) → `ansible-deploy` (Docker + Vault на vm-dev) |
| `k8s`       | `build-and-push-images` → `package-helm-chart` (manual, публикация в Nexus) |

### CI/CD-переменные (Settings → CI/CD → Variables)

| Переменная | Описание |
|---|---|
| `AUTHORIZED_KEY` | `base64 -w0 authorized_key.json` — ключ сервисного аккаунта YC (роль `editor` на каталог), masked |
| `TF_HTTP_PASSWORD` | Access Token проекта/пользователя со scope `api`, `read_api`, masked |
| `TF_VAR_cloud_id`, `TF_VAR_folder_id` | ID облака и каталога |
| `SSH_PRIVATE_KEY` | приватный ключ `~/.ssh/semm_proj` (пара к `ssh_public_key` из `infra/terraform.tfvars`), **тип File**, с переводом строки в конце |
| `VAULT_DEV_ROOT_TOKEN` | root-токен Vault dev-сервера, masked |
| `SPRING_DATASOURCE_USERNAME`, `SPRING_DATASOURCE_PASSWORD`, `SPRING_DATA_MONGODB_URI` | необязательно; по умолчанию совпадают с `values.yaml` чарта |
| `DOCKER_USER`, `DOCKER_PASSWORD` | DockerHub |
| `NEXUS_HELM_REPO`, `NEXUS_HELM_REPO_USER`, `NEXUS_HELM_REPO_PASSWORD` | Helm-репозиторий Nexus |

## Terraform

* Облачная сеть + подсеть, группа безопасности (вход только TCP 22 и 8200, выход — всё),
  ВМ `vm-dev` (ru-central1-a) и `vm-prod` (ru-central1-d, отдельная подсеть — квота на объём HDD считается по зонам) с этой группой безопасности.
* State хранится в GitLab (**Operate → Terraform states**, имя `tfstate`). Адреса backend'а
  передаются через `TF_HTTP_ADDRESS`/`TF_HTTP_LOCK_ADDRESS`/`TF_HTTP_UNLOCK_ADDRESS` из `.gitlab-ci.yml`.

Локальный запуск:

```bash
cd infra
export TF_HTTP_ADDRESS=https://cloud-services-engineer.gitlab.students-projects.ru/api/v4/projects/<id>/terraform/state/tfstate
export TF_HTTP_LOCK_ADDRESS=$TF_HTTP_ADDRESS/lock TF_HTTP_UNLOCK_ADDRESS=$TF_HTTP_ADDRESS/lock
export TF_HTTP_PASSWORD=<token> TF_VAR_cloud_id=... TF_VAR_folder_id=...
TF_CLI_CONFIG_FILE=.terraformrc terraform init && terraform plan
```

## Тесты

* **checkov**: `cd infra && checkov --config-file .checkov.yml` — встроенные проверки Yandex Cloud
  + custom-политика `ensure_yandex_instance_has_labels`. `soft-fail: true`, поэтому failed-проверки не роняют пайплайн.
* **terratest** (`infra/test`):
  * `TestVirtualMachineAvailability` — имена ВМ, наличие их в облаке, доступность TCP 22 по внешним IP;
  * `TestProdVMSecurityGroup` — у `vm-prod` назначена группа безопасности, её имя в облаке совпадает
    с `security_group_name` из `terraform.tfvars`, входящие порты — только 22 и 8200.

## Vault

Vault запускается в dev-режиме в Docker на `vm-dev`: `http://<vm-dev-ip>:8200`.
Dev-сервер автоматически инициализирован и распечатан (unseal не требуется), root-токен = `VAULT_DEV_ROOT_TOKEN`.
Плейбук включает KV v2 по пути `kv/` и записывает секреты в `kv/sausage-store`
(именно этот путь читает backend: `spring.config.import=vault://kv/${spring.application.name}`):

* `spring.datasource.username`
* `spring.datasource.password`
* `spring.data.mongodb.uri`

Dev-режим хранит данные в памяти: после перезапуска контейнера/ВМ повторите пайплайн `OPERATION=ansible`.

Проверка вручную на ВМ:

```bash
docker exec -e VAULT_TOKEN=<token> vault vault status
docker exec -e VAULT_TOKEN=<token> vault vault kv get kv/sausage-store
```

## Kubernetes / ArgoCD

1. `OPERATION=k8s` собирает образы и публикует чарт в Nexus с версией `1.0.<pipeline iid>`.
2. В ArgoCD: Settings → Repositories → Connect repo, тип **HELM**, URL Helm-репозитория Nexus, логин/пароль Nexus.
3. Applications → New App → Edit as YAML — содержимое [argocd/sausage-store-app.yaml](argocd/sausage-store-app.yaml)
   с вашими значениями → Create → Sync.

Namespace: `ep-namespace-12b85dc90ad943ee94beee82-g1` (kubeconfig в репозиторий не кладётся).
В кластере есть metrics-server (HPA работает), CRD VerticalPodAutoscaler нет, TLS-секрет
`2sem-students-projects-wildcard-secret` уже лежит в namespace. Gatekeeper требует уникальный host у Ingress.

Ресурсы чарта подобраны под квоту namespace (requests ≤ 2 CPU / 1000Mi, limits ≤ 3 CPU / 2500Mi).
VPA выключен (`backend.vpa.enabled: false`) — CRD в кластере отсутствует, с ним sync упадёт.
