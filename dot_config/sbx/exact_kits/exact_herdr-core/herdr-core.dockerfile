FROM docker.io/library/debian:trixie-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl
RUN set -eu; \
    curl -fsSL https://releases.herdr.dev/core/install.sh -o /install-core.sh; \
    HC_INSTALL_DIR=/usr/local/bin sh /install-core.sh; \
    install -d /skills/herdr-core; \
    { printf '%s\n' '---' 'name: herdr-core' 'description: Operate Herdr App terminals and agents with hc.' '---' ''; \
      hc --skill; } > /skills/herdr-core/SKILL.md
FROM scratch
COPY --from=build /usr/local/bin/ /usr/local/bin/
COPY --from=build /skills/herdr-core/ /usr/local/share/herdr-core/skills/herdr-core/
