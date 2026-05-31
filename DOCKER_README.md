# VITA Docker Environment

This Docker image packages the VITA (Vision-to-Action Flow Matching Policy) experiment environment with all dependencies.

## Prerequisites

- Docker with GPU support (nvidia-docker2)
- NVIDIA GPU with CUDA 12.1+ support

## Build

```bash
docker build -t vita-experiment .
```

## Run

### Basic usage
```bash
docker run --gpus all -it --rm \
    -v $(pwd):/workspace \
    -p 8080:8080 \
    vita-experiment
```

### With dataset volume
```bash
docker run --gpus all -it --rm \
    -v $(pwd):/workspace \
    -v /path/to/datasets:/workspace/gym-av-aloha/outputs \
    -p 8080:8080 \
    vita-experiment
```

### Run training
```bash
docker run --gpus all -it --rm \
    -v $(pwd):/workspace \
    vita-experiment \
    bash -c "conda run -n vita python -m flare.train policy=baseline task=hook_package ..."
```

## Included Components

- CUDA 12.1 with cuDNN 8
- Miniconda3
- Python 3.10
- PyTorch with CUDA support
- All VITA dependencies (see environment.yml)

## Monitoring

The container exposes port 8080 for the training monitoring dashboard.

## Notes

- The container uses the `vita` conda environment by default
- GPU memory requirements: ~12GB per training task
- Dataset directory should be mounted to `/workspace/gym-av-aloha/outputs`
