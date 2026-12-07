import socket

import redis
from flask import Flask

app = Flask(__name__)
cache = redis.Redis(host="redis", port=6379)

@app.route("/")
def hello():
    count = cache.incr("hits")
    return f"Hello World! Pod: {socket.gethostname()} | Visits: {count}\n"


@app.route("/metrics")
def metrics():
    count = int(cache.get("hits") or 0)
    return (
        "# HELP view_count Total visits to the Flask home page\n"
        "# TYPE view_count counter\n"
        f"view_count {count}\n",
        200,
        {"Content-Type": "text/plain; version=0.0.4; charset=utf-8"},
    )
