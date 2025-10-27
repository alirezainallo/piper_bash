from flask import Flask, request, render_template_string, send_file, flash, redirect, url_for
import requests
from io import BytesIO

app = Flask(__name__)
app.secret_key = "replace-with-a-secret-key"

# === Piper Server URL ===
PIPER_URL = "http://188.245.184.197:8082"   # no endpoint, direct POST

# === HTML Page ===
HTML_PAGE = """
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>Piper TTS Web Client</title>
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <style>
    body {font-family:system-ui,Segoe UI,Roboto,Arial;background:#f5f7fa;padding:30px;}
    .container {max-width:800px;margin:auto;background:#fff;padding:25px;border-radius:10px;
                box-shadow:0 4px 16px rgba(0,0,0,0.08);}
    textarea {width:100%;height:240px;font-size:15px;padding:12px;border-radius:8px;
              border:1px solid #ccc;resize:vertical;}
    button {margin-top:18px;padding:14px 26px;font-size:16px;font-weight:600;
            background:#2563eb;color:#fff;border:0;border-radius:8px;cursor:pointer;}
    button:hover {background:#1e4ed8;}
    h2 {margin-top:0;color:#111;}
    .error {color:#c00;margin-top:12px;}
  </style>
</head>
<body>
  <div class="container">
    <h2>Piper Text-to-Speech</h2>
    <form method="post" action="/speak">
      <label for="text">Enter text:</label><br>
      <textarea id="text" name="text" placeholder="Type your text here..." required></textarea><br>
      <button type="submit">Generate & Download</button>
    </form>

    {% with messages = get_flashed_messages() %}
      {% if messages %}
        <div class="error">
          {% for m in messages %}
            <p>{{ m }}</p>
          {% endfor %}
        </div>
      {% endif %}
    {% endwith %}
  </div>
</body>
</html>
"""

@app.route("/", methods=["GET"])
def index():
    return render_template_string(HTML_PAGE)

@app.route("/speak", methods=["POST"])
def speak():
    text = request.form.get("text", "").strip()
    if not text:
        flash("Please enter some text.")
        return redirect(url_for("index"))

    try:
        # Send POST directly to Piper server
        response = requests.post(
            PIPER_URL,
            json={"text": text},
            headers={"Content-Type": "application/json"},
            timeout=120,
        )
    except requests.RequestException as e:
        flash(f"Error connecting to Piper server: {e}")
        return redirect(url_for("index"))

    if response.status_code != 200:
        flash(f"Piper server returned status code {response.status_code}")
        return redirect(url_for("index"))

    # Return the audio file as download
    buf = BytesIO(response.content)
    buf.seek(0)
    return send_file(
        buf,
        as_attachment=True,
        download_name="piper_output.wav",
        mimetype="audio/wav"
    )

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
