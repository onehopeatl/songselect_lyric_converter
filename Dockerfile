FROM python:3.14-alpine

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1
WORKDIR /app

COPY app/requirements-pip.txt app/requirements.txt ./
# Require the available Alpine security updates even when the base image is older.
RUN apk upgrade --no-cache \
    && apk add --no-cache 'zlib>=1.4-r0' 'libcrypto3>=3.5.10-r0' 'libssl3>=3.5.10-r0' \
    && python -m pip install --upgrade --require-hashes -r requirements-pip.txt \
    && python -m pip --version \
    && python -m pip install --require-hashes -r requirements.txt \
    && addgroup -S converter \
    && adduser -S -G converter converter

COPY app/ /app/
ARG APP_VERSION=docker-dev-build
RUN python -c "import sys; assert sys.version_info >= (3, 14, 10), 'Python 3.14.10 or newer is required'" \
    && printf '%s\n' "$APP_VERSION" > sslc_app_version

USER converter
EXPOSE 8080
CMD ["gunicorn", "--config", "gunicorn_config.py", "webapp:app"]
