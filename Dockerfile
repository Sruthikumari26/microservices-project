
# Copyright 2020 Google LLC
# Licensed under the Apache License, Version 2.0

# Stage 1: Base image
FROM python:3.10-slim-bookworm AS base

# Stage 2: Builder
FROM base AS builder

# Install required system packages
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        wget \
        g++ \
    && rm -rf /var/lib/apt/lists/*

# Download gRPC health probe
ENV GRPC_HEALTH_PROBE_VERSION=v0.4.18

RUN wget -qO /bin/grpc_health_probe \
    https://github.com/grpc-ecosystem/grpc-health-probe/releases/download/${GRPC_HEALTH_PROBE_VERSION}/grpc_health_probe-linux-amd64 \
    && chmod +x /bin/grpc_health_probe

# Copy requirements
WORKDIR /build

COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Stage 3: Application image
FROM base AS without-grpc-health-probe-bin

# Enable unbuffered logging
ENV PYTHONUNBUFFERED=1

# Enable profiler
ENV ENABLE_PROFILER=1

# Set working directory
WORKDIR /email_server

# Copy installed Python packages
COPY --from=builder /usr/local/lib/python3.10/ /usr/local/lib/python3.10/

# Copy application files
COPY . .

# Expose application port
EXPOSE 8080

# Start application
ENTRYPOINT ["python", "email_server.py"]

# Stage 4: Final image
FROM without-grpc-health-probe-bin

# Copy gRPC health probe
COPY --from=builder /bin/grpc_health_probe /bin/grpc_health_probe
