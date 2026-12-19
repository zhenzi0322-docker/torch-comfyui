

## 拉取镜像

```bash
docker pull zhenzi0322/torch-comfyui:latest
```

使用镜像

`docker-compose.yml`:

```yaml
services:
  comfyui-gpu0:
    image: torch-comfyui:latest
    container_name: comfyui-gpu0
    runtime: nvidia
    hostname: comfyui-gpu0
    environment:
      - NVIDIA_VISIBLE_DEVICES=0
      - HOSTNAME=001
    volumes:
      - ./server:/workspace/server
      - ./flux2Comfyui:/workspace/flux2Comfyui
      - ./logs/comfyui-gpu0:/workspace/logs
      - ./server/conf/config/monitor.conf:/etc/supervisor/conf.d/monitor.conf
    shm_size: "16g"
    mem_limit: 80g
    cpuset: "4-18"
    command: [ "supervisord", "-c", "/etc/supervisor/supervisord.conf", "-n" ]
    stdin_open: true
    tty: true
    restart: unless-stopped
```

## 构建

仓库里有 3 个 Dockerfile，对应不同 CUDA 版本，构建时必须用 `-f` 指定：

| 文件 | CUDA / PyTorch | CI 标签 |
| --- | --- | --- |
| `Dockerfile` | cu13.0 / 2.10 | `latest-cu13.0` |
| `Dockerfile.cuda12.8` | cu12.8 / 2.11 | `latest-cu12.8` |
| `Dockerfile.cuda13.2` | cu13.2 / 2.12 | `latest-cu13.2` |

本地构建（标签不带命名空间，与上面 compose 的 `image: torch-comfyui:latest` 对齐）：

```bash
docker build -f Dockerfile -t torch-comfyui:latest .
```

其他 CUDA 变体：

```bash
docker build -f Dockerfile.cuda12.8 -t torch-comfyui:latest-cu12.8 .
docker build -f Dockerfile.cuda13.2 -t torch-comfyui:latest-cu13.2 .
```

推到 Docker Hub：

```bash
docker login
docker tag torch-comfyui:latest zhenzi0322/torch-comfyui:latest
docker push zhenzi0322/torch-comfyui:latest
```

注意事项：

- `Dockerfile` 的基础镜像目前是 `zhenzi0322/torch-comfyui:latest-cu13.0`（即它自己上一次发布的镜像），构建前会先拉十几 GB，且镜像体积逐次累积。想从干净的 PyTorch 基础镜像构建，把第 1、2 行的 `FROM` 换回 `pytorch/pytorch:2.10.0-cuda13.0-cudnn9-runtime`。
- 安装 sam2 需要访问 GitHub（`pip install git+https://github.com/facebookresearch/sam2`），国内机器加代理：`docker build --build-arg HTTPS_PROXY=http://127.0.0.1:7890 -f Dockerfile -t torch-comfyui:latest .`
- 在 ARM 机器（如 Apple Silicon）上构建要显式指定平台，否则产出的镜像无法在 x86 GPU 服务器运行：`docker buildx build --platform linux/amd64 -f Dockerfile -t torch-comfyui:latest --load .`

正式发布建议走 CI，不用本机构建：

- Actions → **Publish to Docker Hub**：手动触发，构建并覆盖 `:latest`
- 打 git tag（`v*`）或手动触发 **Build and Push Docker Image**：推送阿里云 ACR

## 测试显卡是否可用

```
docker run --rm --runtime=nvidia nvidia/cuda:12.6.0-base-ubuntu22.04 nvidia-smi
```

```
docker run --rm --runtime=nvidia -e NVIDIA_VISIBLE_DEVICES=0 <镜像> python -c "import torch; print('CUDA可用:', torch.cuda.is_available()); print('GPU数量:', torch.cuda.device_count()); print('PyTorch:', torch.__version__); print('CUDA:', torch.version.cuda)"
```
