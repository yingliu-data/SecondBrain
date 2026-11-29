# syntax=docker/dockerfile:1
# tools image. Build context = the REPO ROOT (one uv workspace: root
# pyproject.toml + uv.lock): docker build -f tools/Dockerfile .
# tools/Dockerfile.dockerignore keeps the context small.
FROM python:3.12-slim
COPY --from=ghcr.io/astral-sh/uv:0.12.3 /uv /uvx /bin/

ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never
WORKDIR /srv

# Dependency layer first so code-only changes reuse the cache. The frozen
# lock needs every member's pyproject.toml, not their code.
COPY pyproject.toml uv.lock ./
COPY tools/pyproject.toml tools/
COPY ast-everything/pyproject.toml ast-everything/
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --package secondbrain-tools --no-install-workspace

COPY tools/tools_mcp tools/tools_mcp
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --package secondbrain-tools

WORKDIR /srv/tools
ENV PATH="/srv/.venv/bin:$PATH"
EXPOSE 8000
CMD ["python", "-m", "tools_mcp.server"]
