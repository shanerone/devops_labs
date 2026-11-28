# Лабораторная работа № 8 — Docker Compose и мониторинг
# Кайгородцев Матвей ИТ-1,2-2024

На macOS в Docker Desktop запущены два проекта: Flask с Redis и мониторинг на Prometheus и Grafana.

## Запуск

Чтоб запустить, открыть Docker Desktop и выполнить команды из папки лабораторной:

```bash
docker compose -f flask_redis/compose.yaml up -d --build
docker compose -f monitoring/compose.yaml up -d
```

## Что сделано

### Счётчик посещений

Flask показывает число запросов к главной странице и хранит счётчик в Redis. На скриншоте [главной страницы](http://localhost:8000) видно `Visits: 61`.

![Счётчик посещений во Flask](screenshots/flask.png)

### Проверка доступности

Blackbox Exporter проверяет Flask по адресу `http://host.docker.internal:8000`. В [Prometheus](http://localhost:9090/query) значение `probe_success = 1` означает, что HTTP-проверка прошла успешно.

![Результат проверки доступности в Prometheus](screenshots/prometheus-probe.png)

### Допзадание — метрика посещений

Flask отдаёт счётчик `view_count` через маршрут `/metrics`. Prometheus собирает его в задаче `flask-metrics`. На скриншоте результат запроса `view_count{job="flask-metrics"}` равен 71.

![Счётчик view_count в Prometheus](screenshots/prometheus-view-count.png)

### Дашборд Grafana

В [Grafana](http://localhost:3000) сделаны два графика: доступность Flask и посещения в минуту. Для второго используется запрос:

```promql
rate(view_count{job="flask-metrics"}[1m]) * 60
```

Около 4 запросов в минуту дают автоматические проверки Blackbox. Во время ручных обновлений страницы частота выросла примерно до 16 запросов в минуту.

![Дашборд Grafana с двумя графиками](screenshots/grafana.png)
