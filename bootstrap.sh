#!/usr/bin/env bash
set -euo pipefail

PROJECT="cineflow"
echo ""
echo "======================================================"
echo "  CineFlow Enterprise Bootstrap - McTouch Media"
echo "======================================================"
echo ""

if [ -d "$PROJECT" ]; then
  echo "Folder '$PROJECT' already exists. Updating files inside it."
else
  mkdir -p "$PROJECT"
  echo "Created $PROJECT/"
fi
cd "$PROJECT"

mkdir -p web worker
echo "Created web/ and worker/"

cat > .gitignore <<'EOF'
__pycache__/
*.pyc
.env
*.log
/tmp/
node_modules/
.DS_Store
EOF
echo "Wrote .gitignore"

cat > render.yaml <<'EOF'
services:
  - type: web
    name: cineflow-worker
    runtime: docker
    rootDir: worker
    dockerfilePath: ./Dockerfile
    healthCheckPath: /health
    plan: free
    envVars:
      - key: DATA_DIR
        value: /tmp/cineflow_data
      - key: MEDIA_ROOT
        value: /tmp/cineflow_media
      - key: WEB_URL
        value: https://cineflow-web.onrender.com
      - key: ALLOWED_ORIGINS
        value: https://cineflow-web.onrender.com,https://mctouchmedia.com,http://localhost:8000,http://127.0.0.1:8000
      - key: NVIDIA_API_KEY
        sync: false
      - key: NVIDIA_LLM_MODEL
        sync: false
      - key: ELEVENLABS_API_KEY
        sync: false
      - key: OPENAI_API_KEY
        sync: false
      - key: DATABASE_URL
        sync: false
      - key: R2_ACCOUNT_ID
        sync: false
      - key: R2_ACCESS_KEY_ID
        sync: false
      - key: R2_SECRET_ACCESS_KEY
        sync: false
      - key: R2_BUCKET
        value: cineflow-media
      - key: R2_PUBLIC_URL
        sync: false

  - type: web
    name: cineflow-web
    runtime: static
    rootDir: web
    staticPublishPath: .
    routes:
      - type: rewrite
        source: /*
        destination: /index.html
EOF
echo "Wrote render.yaml"

cat > worker/requirements.txt <<'EOF'
fastapi>=0.115.0
uvicorn[standard]>=0.30.0
pydantic>=2.7.0
loguru>=0.7.2
boto3>=1.34.0
psycopg2-binary>=2.9.9
faster-whisper>=1.0.3
edge-tts>=6.1.12
EOF
echo "Wrote worker/requirements.txt"

cat > worker/Dockerfile <<'EOF'
FROM python:3.12-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

ENV DATA_DIR=/tmp/cineflow_data \
    MEDIA_ROOT=/tmp/cineflow_media \
    PORT=8000

EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')" || exit 1

CMD ["sh", "-c", "uvicorn main:app --host 0.0.0.0 --port ${PORT:-8000} --workers 1"]
EOF
echo "Wrote worker/Dockerfile"

if [ ! -f worker/main.py ]; then
  cat > worker/main.py <<'EOF'
# Paste your hardened worker/main.py here.
EOF
  echo "Created worker/main.py placeholder"
else
  echo "Kept existing worker/main.py"
fi

if [ ! -f web/index.html ]; then
  cat > web/index.html <<'EOF'
<!DOCTYPE html>
<html><body><p>Replace this file with your CineFlow index.html.</p></body></html>
EOF
  echo "Created web/index.html placeholder"
else
  echo "Kept existing web/index.html"
fi

cat > README.md <<'EOF'
# CineFlow Enterprise - McTouch Media

- `web/index.html` - Unified CineFlow web app
- `worker/main.py` - FastAPI worker
- `render.yaml` - Render Blueprint
EOF
echo "Wrote README.md"

if command -v git >/dev/null 2>&1; then
  if [ ! -d .git ]; then
    git init -b main >/dev/null 2>&1 || git init
  fi
  git add .
  git commit -m "CineFlow Enterprise v3.0: hardened bootstrap structure" >/dev/null 2>&1 || true
  echo "Git repository ready"
fi

echo ""
echo "Done! Next: copy index.html -> web/index.html and worker/main.py -> worker/main.py"
