# 基础镜像
FROM ubuntu:24.04

# 避免交互模式提示
ENV DEBIAN_FRONTEND=noninteractive

# 维护者信息
LABEL maintainer="qindakun<qindakun@yahoo.com>"

# 替换阿里云源
RUN sed -i 's/archive.ubuntu.com/mirrors.aliyun.com/g' /etc/apt/sources.list && \
    sed -i 's/security.ubuntu.com/mirrors.aliyun.com/g' /etc/apt/sources.list

# 安装依赖（修复i386架构顺序）
RUN dpkg --add-architecture i386 && \
    apt update && \
    apt install -y --no-install-recommends \
    wget \
    curl \
    gnupg2 \
    software-properties-common \
    xvfb \
    x11vnc \
    fluxbox \
    net-tools \
    supervisor \
    libasound2-plugins:i386 \
    libncurses6:i386 \
    libudev1:i386 \
    libx11-6:i386 \
    libxext6:i386 && \
    rm -rf /var/lib/apt/lists/*

# 浏览器访问 VNC 8080
RUN wget https://github.com/novnc/noVNC/archive/refs/tags/v1.4.0.tar.gz -O /tmp/novnc.tar.gz && \
    tar -xzf /tmp/novnc.tar.gz -C /opt && \
    mv /opt/noVNC-1.4.0 /opt/novnc && \
    ln -s /opt/novnc/vnc.html /opt/novnc/index.html && \
    rm /tmp/novnc.tar.gz
	
# 配置supervisor（核心：管理xvfb/x11vnc/fluxbox进程）
RUN mkdir -p /var/log/supervisor
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# 暴露端口
EXPOSE 5901 8080

# 启动supervisor（替代bash，保证容器持续运行）
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]