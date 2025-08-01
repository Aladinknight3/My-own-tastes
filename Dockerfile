FROM ghcr.io/astral-sh/uv:bookworm-slim

RUN useradd -m -s /bin/bash -U -u 1000 app && \
    mkdir /staticfiles && \
    chown app:app /staticfiles
USER app

COPY docker/entrypoint.sh /
COPY docker/django_init.d /django_init.d
COPY docker/gunicorn.conf.py /

ARG DJANGO_SITE="myproject"
ENV DJANGO_SETTINGS_MODULE="$DJANGO_SITE.settings"

ARG STATIC_ROOT=/staticfiles
ENV STATIC_ROOT=$STATIC_ROOT

WORKDIR /app

COPY .python-version pyproject.toml uv.lock /app/

RUN --mount=type=cache,target=/app/.cache \
    uv python install && \
    uv venv && \
    uv sync --no-install-project --no-dev --extra production

COPY . /app

RUN --mount=type=cache,target=/app/.cache \
    uv sync --no-dev --extra production && \
    uv run python -m $DJANGO_SITE collectstatic --noinput

ENV PATH="/app/.venv/bin:$PATH"

ARG WEB_CONCURRENCY=""
ENV WEB_CONCURRENCY=$WEB_CONCURRENCY

ENV DEBUG=off

ARG HOST=0.0.0.0
ENV HOST=$HOST
ARG PORT=8000
ENV PORT=$PORT

EXPOSE $PORT
ENTRYPOINT ["/entrypoint.sh"]
CMD []
