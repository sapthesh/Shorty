# Shorty in Docker — build the Blood binary, ship only the binary.
# The binary needs only glibc + libm, so the runtime image stays small.
# It listens on 0.0.0.0:8080 and keeps links in /data/shorty.db —
# mount a persistent volume at /data so links survive redeploys.

FROM ubuntu:24.04 AS build
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates clang git \
    && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://blood-lang.org/install.sh | sh
ENV PATH="/root/.blood/bin:$PATH"
WORKDIR /src
COPY main.blood package.blood package.lock ./
RUN blood build --release -o shorty-bin

FROM debian:bookworm-slim
RUN mkdir -p /data
COPY --from=build /src/shorty-bin /usr/local/bin/shorty
WORKDIR /data
EXPOSE 8080
CMD ["shorty"]
