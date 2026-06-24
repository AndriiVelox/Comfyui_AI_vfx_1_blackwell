# 1. Base stable AI image from RunPod (CUDA 12.4 + PyTorch)
FROM runpod/pytorch:2.4.0-py3.11-cuda12.4.1-devel-ubuntu22.04

# 2. Set environment variables for universal GPU compatibility (Ampere, Ada, Hopper, Blackwell)
ENV DEBIAN_FRONTEND=noninteractive
ENV TORCH_CUDA_ARCH_LIST="8.0;8.9;9.0"
ENV PYTHONUNBUFFERED=1

# 3. Install system graphics libraries and Linux utilities
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1-mesa-glx libgl1-mesa-dri libglib2.0-0 libgomp1 git ffmpeg rsync \
    && rm -rf /var/lib/apt/lists/*

# 4. Clone ComfyUI and bake an exact copy of custom nodes into the image as a backup
RUN git clone https://github.com/comfyanonymous/ComfyUI.git /opt/ComfyUI_backup && \
    cd /opt/ComfyUI_backup && \
    git checkout f6c162dd && \
    mkdir -p custom_nodes && cd custom_nodes && \
    git clone https://github.com/MoonGoblinDev/Civicomfy && \
    git clone https://github.com/pythongosssss/ComfyUI-Custom-Scripts && \
    git clone https://github.com/PozzettiAndrea/ComfyUI-DepthAnythingV3 && \
    git clone https://github.com/yolain/ComfyUI-Easy-Use && \
    git clone https://github.com/kijai/ComfyUI-Florence2 && \
    git clone https://github.com/kijai/ComfyUI-GIMM-VFI && \
    git clone https://github.com/PozzettiAndrea/ComfyUI-GeometryPack && \
    git clone https://github.com/ltdrdata/ComfyUI-Impact-Pack && \
    git clone https://github.com/kijai/ComfyUI-KJNodes && \
    git clone https://github.com/ltdrdata/ComfyUI-Manager.git && \
    git clone https://github.com/mickmumpitz/ComfyUI-Mickmumpitz-Nodes && \
    git clone https://github.com/1038lab/ComfyUI-MiniCPM.git && \
    git clone https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite && \
    git clone https://github.com/drozbay/ComfyUI-WanVaceAdvanced && \
    git clone https://github.com/kijai/ComfyUI-WanVideoWrapper && \
    git clone https://github.com/chflame163/ComfyUI_LayerStyle.git && \
    git clone https://github.com/ssitu/ComfyUI_UltimateSDUpscale && \
    git clone https://github.com/cubiq/ComfyUI_essentials && \
    git clone https://github.com/ClownsharkBatwing/RES4LYF && \
    git clone https://github.com/Fannovel16/comfyui_controlnet_aux && \
    git clone https://github.com/rgthree/rgthree-comfy

# 5. Create intelligent verification entrypoint script
RUN echo '#!/bin/bash\n\
if [ ! -d "/workspace/ComfyUI" ]; then\n\
    echo "=== 🆕 NEW VOLUME DETECTED! Deploying ComfyUI and custom nodes... ==="\n\
    rsync -a /opt/ComfyUI_backup/ /workspace/ComfyUI/\n\
    \n\
    echo "=== 📦 Creating isolated virtual environment... ==="\n\
    python3 -m venv /workspace/ComfyUI/.venv\n\
    /workspace/ComfyUI/.venv/bin/pip install --upgrade pip\n\
    \n\
    echo "=== 🚀 Installing PyTorch with CUDA 12.4 support... ==="\n\
    /workspace/ComfyUI/.venv/bin/pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124\n\
    \n\
    echo "=== ⚙️ Installing base requirements and node dependencies... ==="\n\
    /workspace/ComfyUI/.venv/bin/pip install -r /workspace/ComfyUI/requirements.txt\n\
    /workspace/ComfyUI/.venv/bin/pip install bitsandbytes accelerate diffusers transformers tokenizers safetensors onnxruntime-gpu scipy opencv-python-headless\n\
    \n\
    echo "=== ⚡️ Compiling acceleration packages for Blackwell architecture... ==="\n\
    /workspace/ComfyUI/.venv/bin/pip install flash-attn sageattention==1.0.6 --no-build-isolation\n\
    echo "=== 🎉 Workspace successfully deployed! Ready for models. ==="\n\
else\n\
    echo "=== ✅ EXISTING ENVIRONMENT FOUND! Skipping deployment, launching in 2 seconds... ==="\n\
fi\n\
\n\
cd /workspace/ComfyUI\n\
exec .venv/bin/python3 main.py --listen 0.0.0.0 --port 8188\n\
' > /entrypoint.sh && chmod +x /entrypoint.sh

# 6. Expose port for ComfyUI Web UI
EXPOSE 8188

# 7. Set entrypoint script execution
ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]
