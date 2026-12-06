#!/usr/bin/env bash

ensure_micromamba() {
    if [[ -x "$MICROMAMBA" ]]; then return 0; fi
    if ! command -v curl >/dev/null 2>&1 || ! command -v tar >/dev/null 2>&1; then
        echo "Erro: curl e tar são necessários para instalar o Micromamba." >&2
        return 1
    fi
    mkdir -p "$TOOLS_DIR"
    echo "Instalando Micromamba em $MICROMAMBA..."
    curl -Ls https://micro.mamba.pm/api/micromamba/linux-64/latest | tar -xvj -C "$TOOLS_DIR" bin/micromamba
}

ensure_cuda_toolchain() {
    ensure_micromamba
    local packages=(
        'cuda-nvcc=12.9.86'
        'cuda-cudart-dev=12.9.79'
        'libcublas-dev=12.9.2.10'
    )
    "$MICROMAMBA" install -y -p "$CUDA_PREFIX" -c conda-forge "${packages[@]}"
    if [[ ! -f "$CUDA_PREFIX/targets/x86_64-linux/include/nvml.h" ]]; then
        echo "Erro: nvml.h ausente. Instale o pacote libnvidia-ml-dev." >&2
        return 1
    fi
}

build_llama_cpp() {
    if [[ ! -f "$LLAMA_CPP_SRC/CMakeLists.txt" ]]; then
        echo "Erro: código-fonte do llama.cpp não encontrado. Execute '$0 install'." >&2
        return 1
    fi
    ensure_cuda_toolchain
    local cmake_args=(
        -DCMAKE_BUILD_TYPE=Release
        -DCMAKE_CUDA_COMPILER="$CUDA_PREFIX/bin/nvcc"
        -DCUDAToolkit_ROOT="$CUDA_PREFIX"
        -DCMAKE_CUDA_ARCHITECTURES="${CUDA_ARCHITECTURES:-61}"
        -DGGML_CUDA=ON
        -DLLAMA_BUILD_TESTS=OFF
        -DLLAMA_BUILD_EXAMPLES=OFF
        -DLLAMA_BUILD_SERVER=ON
    )
    local build_args=(--config Release --parallel "${BUILD_JOBS:-8}" --target llama-cli llama-server)
    echo "Configurando llama.cpp com CUDA 12.9 (arquitetura ${CUDA_ARCHITECTURES:-61})..."
    cmake -S "$LLAMA_CPP_SRC" -B "$LLAMA_BUILD_DIR" "${cmake_args[@]}"
    cmake --build "$LLAMA_BUILD_DIR" "${build_args[@]}"
}
