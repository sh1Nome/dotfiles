FROM scratch AS source
ADD https://github.com/backnotprop/pstack.git /pstack/

FROM scratch
COPY --from=source /pstack/skills/ /usr/local/share/pstack/skills/
COPY --from=source /pstack/docs/ /usr/local/share/pstack/docs/
COPY --from=source /pstack/README.md /pstack/LICENSE /usr/local/share/pstack/
