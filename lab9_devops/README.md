# Лабораторная работа № 9 — Kubernetes и Minikube
# Кайгородцев Матвей ИТ-1,2-2024

Перенёс Flask-приложение со счётчиком посещений из прошлой лабы в Kubernetes. Кластер запустил в Ubuntu VM в UTM. Flask работает в пяти репликах, а счётчик хранится в одном Redis.

## Запуск

Из папки лабораторной на Ubuntu VM собрал образ Flask и применил манифесты.

```bash
minikube start --driver=docker --cpus=2 --memory=2200
minikube image build -t flask:v1 flask_redis/
docker pull redis:alpine
minikube image load redis:alpine
minikube kubectl -- apply -f flask_redis_k8s/
minikube kubectl -- rollout status deployment/flask-app
```

В отдельном терминале Ubuntu запустил `minikube tunnel`. Адрес приложения посмотрел командой `minikube kubectl -- get svc service-devops` в колонке `EXTERNAL-IP`. У меня получился `10.105.124.101:8000`.

## Что сделано

### Развёртывание Flask и Redis

Создал два Deployment и два Service. Сервис `service-devops` типа `LoadBalancer` принимает запросы на порту `8000` и передаёт их Flask на порт `5000`. У Redis сервис типа `ClusterIP`, через который Flask подключается к `redis:6379`. На скриншоте узел Minikube в статусе `Ready`, готовы пять реплик Flask и одна реплика Redis.

![Состояние Minikube, подов и сервисов после запуска v1](screenshots/01-cluster.png)

### Проверка Flask v1

Добавил на главную страницу имя пода и сделал 12 запросов через LoadBalancer. Ответили все пять подов Flask. Счётчик `Visits` вырос с 1 до 12, потому что все реплики записывают посещения в один Redis.

![Ответы Flask v1 от разных подов](screenshots/02-flask-v1.png)

### Rolling Update до v5

В `flask_redis/app.py` заменил `Hello World!` на `Hello from v5!`, собрал новый образ и обновил Deployment.

```bash
minikube image build -t flask:v5 flask_redis/
minikube kubectl -- set image deployment/flask-app flask=flask:v5
minikube kubectl -- rollout status deployment/flask-app
minikube kubectl -- get rs
```

Kubernetes постепенно поднял новые поды и завершил обновление. У старого ReplicaSet осталось 0 реплик, у нового готовы все 5.

![Ход Rolling Update и итоговый образ flask:v5](screenshots/03-rolling-update.png)

Повторил запросы на тот же адрес. В ответах появились `Hello from v5!` и имена новых подов. Счётчик продолжил расти с 13 до 24.

![Ответы Flask v5 после обновления](screenshots/04-flask-v5.png)

### Проверка в браузере

С Mac открыл приложение через SSH-проброс на [127.0.0.1:18000](http://127.0.0.1:18000/). На странице видны приветствие из v5, имя пода и `Visits: 25`.

![Главная страница Flask v5 в браузере](screenshots/05-browser.png)
