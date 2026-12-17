FROM docker.io/sbx/codex:latest
USER root
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ffmpeg fonts-noto-cjk \
    && rm -rf /var/lib/apt/lists/*

RUN uv venv /opt/whisper \
    && uv pip install --no-cache --python /opt/whisper/bin/python --torch-backend cpu openai-whisper==20250625 \
    && /opt/whisper/bin/whisper --help >/dev/null

RUN /opt/whisper/bin/python -c "import whisper; whisper.load_model('large-v3', device='cpu', download_root='/opt/whisper')"

COPY --chmod=0755 files/whisper /usr/local/bin/whisper
COPY files/skills/create-short-video/ /usr/local/share/video-editing/skills/create-short-video/
