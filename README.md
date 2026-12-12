# dev-container

通用的测试容器，与任何项目无关：Ubuntu 22.04、系统 Python 3.10、Node 22 和 Node 24、npm，
系统包、Node 和 npm 都走国内镜像。镜像里不含任何客户端 CLI，需要什么在运行时自己安装。

镜像由 GitHub Actions 自动构建，发布在 `ghcr.io/MayyS/dev-container`，同时提供 amd64 和 arm64。

## 使用

```bash
docker pull ghcr.io/maysys/dev-container:latest
docker run --rm -it -v "$PWD:/workspace" ghcr.io/maysys/dev-container:latest
```

在 compose 里引用：

```yaml
services:
  devbox:
    image: ghcr.io/maysys/dev-container:latest
    volumes:
      - .:/workspace
```

`ghcr.io` 后面的用户名必须是小写。要固定版本，把 `latest` 换成某个版本标签，例如 `1.0.0`。

## 什么时候构建

| 触发条件 | 是否构建 | 产出的标签 |
|---|---|---|
| 推送到 `main` | 构建 | `latest` 和提交短哈希 |
| 推送 `v` 开头的标签，如 `v1.0.0` | 构建 | `1.0.0` 和提交短哈希 |
| 在 GitHub 页面上手动触发 | 构建 | 按所在分支或标签决定 |
| 推送到其他分支 | 不构建 | |

发布固定版本：给提交打 `v1.0.0` 这样的标签并推送即可。

## 本地构建

```bash
docker build -t dev-container .
```

来源和版本都是 Dockerfile 顶部的构建参数，换源改一处：

| 参数 | 默认值 | 含义 |
|---|---|---|
| `REGISTRY` | `docker.io` | 基础镜像的镜像站 |
| `APT_MIRROR` | `mirrors.aliyun.com` | 系统包的源 |
| `NODE_MIRROR` | `https://npmmirror.com/mirrors/node` | Node 官方压缩包的下载站 |
| `NPM_REGISTRY` | `https://mirrors.cloud.tencent.com/npm/` | npm 的源 |
| `NODE_VERSION` | `22.24.0` | 默认 Node，装在 `/usr/local` |
| `NODE_DSH_VERSION` | `24.24.0` | 较新的 Node，装在 `/opt/node24` |

本机构建时如果需要走代理，用 Docker 预定义的构建参数，它不会写进镜像：

```bash
docker build --build-arg HTTP_PROXY=http://host.docker.internal:17890 \
             --build-arg HTTPS_PROXY=http://host.docker.internal:17890 .
```

改代理参数不会让缓存失效，要重新下载需加 `--no-cache`。

## 说明

- Node 从 npmmirror 下载官方压缩包并校验 SHA256，不用镜像站上的 Node 镜像：那些镜像的数据块 CDN 在国内网络下很慢。
- `/root/.npmrc` 里有一行 `allow-scripts` 白名单，是 DSH 的原生依赖在安装时需要的。
- `/opt/npm-cache` 是 npm 的下载缓存目录，把它挂成卷可以避免重复下载。
- 本地只在 arm64（macOS 上的 Docker Desktop）上构建和验证过；amd64 版本由自动构建产出，本地没有构建过。
