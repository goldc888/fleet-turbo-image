FROM runpod/pytorch:2.8.0-py3.11-cuda12.8.1-cudnn-devel-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHONUNBUFFERED=1

# System utilities + headless Blender 5.0 / OpenCV runtime libraries
RUN apt-get update && apt-get install -y --no-install-recommends \
        ffmpeg \
        rsync \
        xz-utils \
        curl \
        ca-certificates \
        libx11-6 \
        libxxf86vm1 \
        libxfixes3 \
        libxi6 \
        libxkbcommon0 \
        libsm6 \
        libice6 \
        libgl1 \
        libegl1 \
        libglu1-mesa \
        libxrender1 \
        libxrandr2 \
        libxcursor1 \
        libxinerama1 \
        libgomp1 \
    && rm -rf /var/lib/apt/lists/*

# Install Blender 5.0.1 (Linux x64)
ARG BLENDER_VERSION=5.0.1
ARG BLENDER_SERIES=5.0
RUN curl -fsSL "https://download.blender.org/release/Blender${BLENDER_SERIES}/blender-${BLENDER_VERSION}-linux-x64.tar.xz" \
        -o /tmp/blender.tar.xz \
    && mkdir -p /opt/blender \
    && tar -xJf /tmp/blender.tar.xz -C /opt/blender --strip-components=1 \
    && rm -f /tmp/blender.tar.xz \
    && ln -sf /opt/blender/blender /usr/local/bin/blender

# Pin pre-installed CUDA PyTorch stack so pip never overwrites GPU wheels
RUN python3 -c "import importlib.metadata as m; \
pkgs = [p for p in ('torch','torchvision','torchaudio') if True]; \
lines = []; \
for p in pkgs: \
    try: lines.append(f'{p}=={m.version(p)}'); \
    except m.PackageNotFoundError: pass; \
open('/tmp/torch-constraints.txt','w').write('\n'.join(lines)+'\n')" \
    && cat /tmp/torch-constraints.txt \
    && pip install --no-cache-dir -c /tmp/torch-constraints.txt \
        opencv-contrib-python-headless \
        pymatting \
        scipy \
        pillow \
        tqdm \
        hydra-core \
        iopath \
        sam2 \
        faster-whisper \
        demucs \
    && rm -f /tmp/torch-constraints.txt

# Generic Blender NVIDIA OptiX/CUDA GPU auto-enabler
COPY helpers/blender_optix.py /opt/turbo-helpers/blender_optix.py

# Build-time smoke test (catches dependency issues at $0 build time)
RUN blender --version \
    && ffmpeg -version | head -n 1 \
    && rsync --version | head -n 1 \
    && python3 -c "import torch, torchvision, cv2, pymatting, sam2, faster_whisper, demucs, scipy, PIL; print('IMAGE OK: torch', torch.__version__)"
