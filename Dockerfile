# Shorty in Docker — build the Blood binary, ship only the binary.
# The binary needs only glibc + libm, but it must run on the SAME distro
# version it was built on: Ubuntu 24.04's glibc is 2.39 and the binary
# needs GLIBC_2.38, which Debian bookworm's glibc 2.36 does not have.
# It listens on 0.0.0.0:8080 and keeps links in /data/shorty.db —
# mount a persistent volume at /data so links survive redeploys.

FROM ubuntu:24.04 AS build
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates clang git \
    && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.26
# Blood is pinned to 0.0.26 on purpose: the installer defaults to the
# latest release, and 0.0.28 broke this build (Grant needs a field
# 'source' — package.blood uses the 0.0.26 Grant shape). package.lock
# pins 0.0.26 too. Bump both together, never one alone.
ENV PATH="/root/.blood/bin:$PATH"
WORKDIR /src
COPY main.blood package.blood package.lock ./
RUN blood build --release -o shorty-bin

FROM ubuntu:24.04
RUN mkdir -p /data
COPY --from=build /src/shorty-bin /usr/local/bin/shorty
WORKDIR /data
EXPOSE 8080
CMD ["shorty"]
