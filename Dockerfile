FROM python:3.11-slim as builder

# Set environment variables for UV
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    PYTHONUNBUFFERED=1 \
    PYTHONFAULTHANDLER=1 \
    PYTHONHASHSEED=random

# Install UV
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

WORKDIR /code

# Copy dependency files
COPY pyproject.toml uv.lock README.md ./
COPY .git ./.git

# Copy source code
COPY kgx kgx/

# Install dependencies and build the project
RUN uv sync --frozen --no-cache
RUN uv build

#######################################
FROM python:3.11-slim as runner

# Set environment variables
ENV PYTHONUNBUFFERED=1 \
    PYTHONFAULTHANDLER=1 \
    PATH="/app/.venv/bin:$PATH"

# Install UV in the runtime image
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

# Create non-root user
RUN useradd --create-home --shell /bin/bash kgxuser && \
    mkdir -p /app/data && \
    chown -R kgxuser:kgxuser /app

WORKDIR /app
USER kgxuser

# Copy the built wheel from builder stage
COPY --from=builder /code/dist/*.whl /tmp/

# Create virtual environment and install the package
RUN uv venv && \
    uv pip install --no-cache /tmp/*.whl

# Create data directory for user operations
VOLUME ["/app/data"]

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD python -c "import kgx; print('KGX is healthy')" || exit 1

# Default command
CMD ["kgx", "--help"]
