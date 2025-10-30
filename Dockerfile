FROM python:3.9-slim

WORKDIR /app

# Configuration pour pip (timeout et index mirrors)
ENV PIP_DEFAULT_TIMEOUT=100
ENV PIP_RETRIES=3
ENV PYTHONUNBUFFERED=1

# Mise à jour du système et installation des dépendances système
RUN apt-get update && apt-get install -y \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copie des requirements d'abord (pour mieux utiliser le cache Docker)
COPY requirements.txt .

# Installation de pip avec timeout augmenté et retry
RUN pip install --upgrade pip && \
    pip install --no-cache-dir \
    --timeout=100 \
    --retries=3 \
    -r requirements.txt

COPY . .

EXPOSE 5000

ENV FLASK_APP=app.py
ENV FLASK_ENV=production

CMD ["python", "app.py"]