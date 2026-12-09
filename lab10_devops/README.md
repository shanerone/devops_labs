# Лабораторная работа № 10 — Helm, Kompose и Kustomize
# Кайгородцев Матвей ИТ-1,2-2024

В локальном Kubernetes на macOS разворачиваются два окружения Flask + Redis и стек мониторинга Prometheus + Grafana + Blackbox Exporter. За основу взяты Compose-проект из работы № 8 и манифесты Kubernetes из работы № 9.

## Запуск

Открыть Docker Desktop и выполнить команды из папки лабораторной.

```bash
brew install minikube kompose helm@3
export PATH="$(brew --prefix helm@3)/bin:$PATH"
minikube start -p lab10 --driver=docker
kubectl --context lab10 get nodes
docker build -t flask-lab10:v1 flask_redis/
minikube -p lab10 image load flask-lab10:v1
kubectl --context lab10 apply -k kustomize/dev
kubectl --context lab10 apply -k kustomize/prod
helm --kube-context lab10 lint ./promgra
helm --kube-context lab10 upgrade --install promgra ./promgra --wait
```

## Что сделано

### Dev и prod через Kustomize

В `kustomize/base` лежат общие Deployment и Service для Flask и Redis. В `kustomize/dev` и `kustomize/prod` настроены префиксы имён, метки и переменные окружения.

| Параметр | Dev | Prod |
| --- | --- | --- |
| Сервис Flask | `dev-service-devops` | `prod-service-devops` |
| Порт сервиса | `54321` | `8000` |
| Реплики Flask | 2 | 1 |
| `REDIS_HOST` | `dev-redis` | `prod-redis` |
| `ENV` | `DEVELOPMENT` | `PRODUCTION` |

Посмотреть итоговые манифесты можно через `kubectl kustomize kustomize/dev` и `kubectl kustomize kustomize/prod`.

Чтобы открыть сервисы на Mac, выполнить команды в отдельных вкладках терминала.

```bash
kubectl --context lab10 port-forward svc/dev-service-devops 54321:54321
kubectl --context lab10 port-forward svc/prod-service-devops 8000:8000
```

На страницах [dev](http://127.0.0.1:54321/) и [prod](http://127.0.0.1:8000/) Flask показывает имя пода, окружение и счётчик посещений. У каждого окружения свой счётчик в Redis.

### Мониторинг через Helm

Исходный Compose находится в `monitoring/`. Kompose создаёт заготовку чарта командой `(cd monitoring && kompose convert --chart)`. Доработанный чарт лежит в `promgra/`. Prometheus и Grafana получают конфигурацию через ConfigMap, а их данные сохраняются в PVC. Blackbox Exporter проверяет доступность обоих Flask-сервисов, а Prometheus также читает их `/metrics`.

```bash
kubectl --context lab10 port-forward svc/prometheus 9090:9090
kubectl --context lab10 port-forward svc/grafana 3000:3000
```

Каждый проброс запускается в отдельной вкладке. Для варианта с балансировщиком из методички запустить в отдельной вкладке `minikube -p lab10 tunnel` и задать при установке чарта `--set grafana.service.type=LoadBalancer --set prometheus.service.type=LoadBalancer`. Адреса появятся в `kubectl --context lab10 get svc`. В [Prometheus](http://127.0.0.1:9090/query) можно проверить `probe_success` и `view_count`. В [Grafana](http://127.0.0.1:3000/) источник Prometheus настроен автоматически. Вход для локальной лабораторной: `admin` / `grafana`.

### Обновление релиза

Порт сервиса Grafana и пароль администратора вынесены в `promgra/values.yaml`. Пример обновления порта сервиса до `3456`.

```bash
helm template promgra ./promgra --set grafana.service.port=3456
helm --kube-context lab10 upgrade promgra ./promgra --set grafana.service.port=3456 --wait
helm --kube-context lab10 history promgra
kubectl --context lab10 get svc grafana
```

После обновления Grafana открывается по прежнему локальному адресу после перезапуска проброса командой `kubectl --context lab10 port-forward svc/grafana 3000:3456`.

## Результаты проверки

В Minikube узел `lab10` в состоянии `Ready`. У Flask готовы 2 реплики в dev и 1 в prod.

![Реплики и сервисы dev и prod в Kubernetes](screenshots/kustomize-resources.png)

На страницах Flask видны разные значения `ENV` и имена подов.

![Ответы Flask в dev и prod](screenshots/flask-environments.png)

Prometheus собирает `view_count` с обоих окружений. На скриншоте в Prometheus запрос `probe_success{job="blackbox-http"}` возвращает `1` для обоих окружений.

![Результат probe_success для dev и prod](screenshots/prometheus-probe.png)

Обновление через Helm создало ревизию 2 релиза `promgra`. Порт сервиса Grafana изменился с `3000` на `3456`. После обновления проверил страницу входа, состояние базы Grafana и настройку источника `http://prometheus:9090`.

![Ревизия 2 релиза promgra и порт Grafana 3456](screenshots/helm-upgrade.png)

## Остановка

```bash
helm --kube-context lab10 uninstall promgra
kubectl --context lab10 delete -k kustomize/dev
kubectl --context lab10 delete -k kustomize/prod
minikube stop -p lab10
```
