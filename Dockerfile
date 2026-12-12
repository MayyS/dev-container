# 通用测试容器：Ubuntu 22.04、系统 Python 3.10、两个版本的 Node 和 npm，以及国内镜像源。
# 不包含任何项目和客户端 CLI；把项目目录挂到 /workspace，需要什么工具在运行时自己安装。

# 各类依赖的来源：想换源或升级，改这里或用 --build-arg 覆盖。
#   REGISTRY        基础镜像从哪个镜像站拉
#   APT_MIRROR      系统包的源
#   NODE_MIRROR     Node 官方压缩包的下载站
#   NPM_REGISTRY    npm 的源
ARG REGISTRY=docker.io
ARG APT_MIRROR=mirrors.aliyun.com
ARG NODE_MIRROR=https://npmmirror.com/mirrors/node
ARG NPM_REGISTRY=https://mirrors.cloud.tencent.com/npm/
ARG NODE_VERSION=22.24.0
ARG NODE_DSH_VERSION=24.24.0

FROM ${REGISTRY}/library/ubuntu:22.04

ARG APT_MIRROR
ARG NODE_MIRROR
ARG NPM_REGISTRY
ARG NODE_VERSION
ARG NODE_DSH_VERSION

ENV DEBIAN_FRONTEND=noninteractive \
    NPM_CONFIG_REGISTRY=${NPM_REGISTRY} \
    NPM_CONFIG_CACHE=/opt/npm-cache \
    PYTHONDONTWRITEBYTECODE=1

# amd64 镜像的源是 archive / security.ubuntu.com，arm64 是 ports.ubuntu.com，两种都换。
RUN sed -i \
      -e "s|http://archive.ubuntu.com/ubuntu|http://${APT_MIRROR}/ubuntu|g" \
      -e "s|http://security.ubuntu.com/ubuntu|http://${APT_MIRROR}/ubuntu|g" \
      -e "s|http://ports.ubuntu.com/ubuntu-ports|http://${APT_MIRROR}/ubuntu-ports|g" \
      /etc/apt/sources.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git python3 xz-utils \
    && rm -rf /var/lib/apt/lists/*

# Node 从国内镜像下载官方压缩包并校验 SHA256。
# 不用镜像站上的 Node 镜像：它们的数据块 CDN 在国内网络下很慢，几百 MB 会卡很久。
# amd64 和 arm64 分别对应官方的 x64 和 arm64 包。
RUN set -eu; \
    arch=$(dpkg --print-architecture); \
    case "$arch" in amd64) n=x64 ;; arm64) n=arm64 ;; *) echo "不支持的架构：$arch" >&2; exit 1 ;; esac; \
    cd /tmp; \
    for v in "$NODE_VERSION" "$NODE_DSH_VERSION"; do \
      curl -fsSL "$NODE_MIRROR/v$v/node-v$v-linux-$n.tar.xz" -o "node-v$v-linux-$n.tar.xz"; \
      curl -fsSL "$NODE_MIRROR/v$v/SHASUMS256.txt" -o "SHASUMS256-$v.txt"; \
      grep " node-v$v-linux-$n.tar.xz\$" "SHASUMS256-$v.txt" | sha256sum -c -; \
    done; \
    tar -xJf "node-v$NODE_VERSION-linux-$n.tar.xz" -C /usr/local --strip-components=1 --no-same-owner; \
    mkdir -p /opt/node24; \
    tar -xJf "node-v$NODE_DSH_VERSION-linux-$n.tar.xz" -C /opt/node24 --strip-components=1 --no-same-owner; \
    rm -f /tmp/node-v* /tmp/SHASUMS256-*.txt

# npm 源，以及 dsh 依赖的安装脚本白名单（与 WSL 上的配置一致）。
RUN printf 'registry=%s\nallow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs\n' \
      "${NPM_REGISTRY}" > /root/.npmrc

WORKDIR /workspace
CMD ["bash"]
