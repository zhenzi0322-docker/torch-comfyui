FROM pytorch/pytorch:2.10.0-cuda13.0-cudnn9-runtime
# FROM zhenzi0322/torch-comfyui:latest-cu13.0

ENV HOSTNAME='comfyui-gpu'
ENV PIP_BREAK_SYSTEM_PACKAGES=1
ENV MAX_CONTINUOUS_TASK=5
ENV TASK_NUMBER=1
ENV COMYUI_LIMI_NUMBER=2

WORKDIR /workspace

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        gcc \
        python3-dev \
        build-essential \
        libglib2.0-0 \
        redis-server \
        supervisor \
        tmux \
        vim \
        libmagickwand-dev \
        libgl1 \
        git \
        git-lfs \
        wget \
        vmtouch \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

COPY static/comfyui_requirements.txt /tmp/comfyui_requirements.txt
COPY static/server_requirements.txt /tmp/server_requirements.txt
COPY static/demo.txt /tmp/demo.txt

RUN pip config set global.index-url https://pypi.tuna.tsinghua.edu.cn/simple

# RUN wget -P /tmp https://github.com/nunchaku-ai/nunchaku/releases/download/v1.2.1/nunchaku-1.2.1+cu13.0torch2.10-cp312-cp312-linux_x86_64.whl

# RUN python -m pip install /tmp/nunchaku-1.2.1+cu13.0torch2.10-cp312-cp312-linux_x86_64.whl
RUN python -m pip install pip -U

RUN python -m pip install --no-build-isolation git+https://github.com/facebookresearch/sam2 -vv

RUN python -m pip install -r /tmp/server_requirements.txt && \
    python -m pip install -r /tmp/comfyui_requirements.txt && \
    rm -f /tmp/comfyui_requirements.txt /tmp/server_requirements.txt && mkdir -p /workspace/logs

RUN python -m pip install -r /tmp/demo.txt && rm -f /tmp/demo.txt

RUN python -m pip uninstall flash-attn -y && python -m pip install starlette

# 放到最后：改 conf 下的文件不会再把前面所有 pip 层缓存打掉
# --chmod 直接补上可执行位（git 里 conf/d-restart 是 100644），免掉 mv + chmod 两个层
# COPY 会自动建目标目录，所以原来的 mkdir -p /etc/supervisor/conf.d 也删了
COPY --chmod=0755 conf/d-restart /usr/local/bin/d-restart
COPY conf/redis.conf /etc/redis/redis.conf
COPY conf/redis-service.conf /etc/supervisor/conf.d/