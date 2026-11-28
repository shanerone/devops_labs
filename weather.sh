#!/bin/bash

city=$1

weather=$(curl -s "https://wttr.in/$city?format=j1")

temperature=$(echo "$weather" | jq -r '.current_condition[0].temp_C')
humidity=$(echo "$weather" | jq -r '.current_condition[0].humidity')

echo "<html>
<head>
    <meta charset=\"UTF-8\">
    <title>Погода</title>
</head>
<body>
    <h1>Погода в городе $city</h1>
    <p>Температура: $temperature °C</p>
    <p>Влажность: $humidity%</p>
    <p>Обновлено: $(date)</p>
</body>
</html>" > /opt/homebrew/var/www/index.html
