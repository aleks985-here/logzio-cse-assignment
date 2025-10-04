from flask import Flask, request, jsonify, Response
import logging, sys, time

app = Flask(__name__)

# Configure logging to stdout
handler = logging.StreamHandler(sys.stdout)
formatter = logging.Formatter('%(asctime)s %(levelname)s %(message)s')
handler.setFormatter(formatter)
app.logger.setLevel(logging.INFO)
app.logger.addHandler(handler)

@app.route("/", methods=["GET"])
def hello():
    name = (request.args.get("name") or "").strip()
    if name:
        msg = f'Hello "{name}".'
    else:
        msg = "Hello World"
    # log a single line per request
    app.logger.info(
        "request method=%s path=%s status=%s name=%s",
        request.method, request.path, 200, name if name else "-"
    )
    return Response(msg, 200, {"Content-Type": "text/plain; charset=utf-8"})

@app.route("/healthz", methods=["GET"])
def healthz():
    return jsonify({"status": "ok", "time": int(time.time())}), 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
