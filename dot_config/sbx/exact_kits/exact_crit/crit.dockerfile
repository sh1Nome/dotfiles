FROM docker.io/library/debian:trixie-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://github.com/tomasz-tomczyk/crit/releases/latest/download/crit-linux-amd64 -o /crit \
    && chmod 0755 /crit

FROM scratch
COPY --from=build /crit /usr/local/libexec/crit
COPY --chmod=0755 files/crit /usr/local/bin/crit
