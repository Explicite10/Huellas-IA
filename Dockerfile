FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
# OpenCV y MediaPipe necesitan estas librerías del sistema.
RUN apt-get update && apt-get install -y --no-install-recommends libgl1 libglib2.0-0 libegl1 libgles2 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY app ./app
COPY scripts/proyectos.py ./scripts/

# Sin almacenamiento: lo único persistente es la configuración de proyectos (API keys en hash y
# secretos de firma), en el volumen /config. Corre sin root.
RUN useradd --system --uid 10001 huellas && mkdir /config && chown huellas /config
USER huellas
ENV HUELLAS_PROYECTOS=/config/proyectos.json HUELLAS_DEMO=0
VOLUME /config
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=3)"
# Un solo proceso: las sesiones viven en memoria. --proxy-headers respeta el https del proxy (Caddy/nginx).
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--proxy-headers", "--forwarded-allow-ips", "*"]
