# 改用 Ubuntu 22.04 LTS 基础镜像
FROM ubuntu:22.04

# 关键：提前配置非交互式时区（解决 tzdata 弹窗问题）
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Shanghai

# 第一步：安装基础工具 + 补全 CA 证书 + 更换阿里云源 + supervisor
RUN apt update && \
    # 安装基础工具 + CA 证书 + 时区数据 + supervisor（核心新增）
    apt install -y --no-install-recommends wget curl gnupg2 ca-certificates tzdata supervisor && \
    # 更新 CA 证书
    update-ca-certificates && \
    # 更换阿里云源（加速国内下载）
    sed -i 's/archive.ubuntu.com/mirrors.aliyun.com/g' /etc/apt/sources.list && \
    sed -i 's/security.ubuntu.com/mirrors.aliyun.com/g' /etc/apt/sources.list && \
    apt update && apt upgrade -y && apt clean

# 第二步：安装 WineHQ 官方源 + 依赖（跳过证书验证）
RUN dpkg --add-architecture i386 && \
    # 创建密钥目录
    mkdir -pm755 /etc/apt/keyrings && \
    # 下载 WineHQ 密钥（跳过证书验证）
    wget --no-check-certificate -O /etc/apt/keyrings/winehq-archive.key https://dl.winehq.org/wine-builds/winehq.key && \
    # 下载 WineHQ 源文件（跳过证书验证）
    wget --no-check-certificate -NP /etc/apt/sources.list.d/ https://dl.winehq.org/wine-builds/ubuntu/dists/jammy/winehq-jammy.sources && \
    # 更新源并安装 WineHQ 稳定版（忽略依赖警告）
    apt update && \
    apt install -y --no-install-recommends --allow-unauthenticated winehq-stable && \
    # 清理缓存
    apt clean && rm -rf /var/lib/apt/lists/*

# 第三步：安装桌面/远程控制依赖（无交互，已提前配置时区）
RUN apt update && \
    apt install -y --no-install-recommends \
    # 解压工具
    unzip \
    # 桌面/远程依赖
    xvfb fluxbox x11vnc novnc websockify \
    # Wine 图形依赖
    libxft2 libxrender1 libxi6 libxtst6 libxcb1 && \
    apt clean && rm -rf /var/lib/apt/lists/*

# 第四步：修复 novnc 路径
RUN ln -s /usr/share/novnc/vnc.html /usr/share/novnc/index.html || true

# 第五步：初始化 Wine 64位环境
RUN WINEARCH=win64 WINEPREFIX=/root/.wine wineboot --init && \
    sleep 5 && \
    # 验证 Wine 安装成功
    wine --version

# 第六步：下载 Chrome 绿色版（国内镜像，跳过证书验证）
RUN wget --no-check-certificate https://cdn.npmmirror.com/binaries/chrome-for-testing/122.0.6261.94/win64/chrome-win64.zip \
    -O /root/chrome.zip && \
    unzip /root/chrome.zip -d /root/.wine/drive_c/ && \
    rm -f /root/chrome.zip && \
    # 验证 Chrome 路径
    ls -l /root/.wine/drive_c/chrome-win64/chrome.exe

# 第七步：复制 supervisord 配置文件 + 配置 supervisor 加载路径
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf
# 确保 supervisor 配置目录存在
RUN mkdir -p /var/log/supervisor && \
    # 验证 supervisord 路径（兜底）
    which supervisord

# 恢复前端配置（可选，不影响运行）
ENV DEBIAN_FRONTEND=dialog

# 启动命令（使用绝对路径，兜底）
CMD ["/usr/bin/supervisord", "-n", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
