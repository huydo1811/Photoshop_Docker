# Base image Wine ổn định cho GUI apps (hỗ trợ tốt CS6 portable)
FROM scottyhardy/docker-wine:latest

# Chuyển sang user root
USER root

# Cài các gói cần thiết
RUN apt-get update && apt-get install -y \
    xvfb x11vnc novnc websockify \
    fluxbox \
    winetricks cabextract \
    supervisor \
    && rm -rf /var/lib/apt/lists/*

# Tạo thư mục log cho supervisor
RUN mkdir -p /var/log/supervisor && chmod 777 /var/log/supervisor

# Tạo và cấp quyền cho wineprefix
RUN mkdir -p /root/.wine && chmod -R 777 /root/.wine

WORKDIR /photoshop

# Copy toàn bộ thư mục
COPY App/ /photoshop/App/
COPY Data/ /photoshop/Data/
COPY Other/ /photoshop/Other/
COPY PhotoshopCS6Portable.ini /photoshop/

# Cấp quyền thực thi
RUN chmod -R 755 /photoshop/App/

VOLUME /root/.wine
VOLUME /workspace

# Thiết lập biến môi trường
ENV WINEARCH=win64
ENV WINEPREFIX=/root/.wine
ENV DISPLAY=:99
ENV XDG_RUNTIME_DIR=/tmp/runtime-root

# Tạo thư mục runtime
RUN mkdir -p /tmp/runtime-root && chmod 700 /tmp/runtime-root

# Khởi tạo Wine prefix đơn giản (BỎ vcrun vì CS6 Portable đã có WinSxS)
RUN Xvfb :99 -screen 0 1024x768x16 & \
    export DISPLAY=:99 && \
    sleep 3 && \
    wineboot --init && \
    sleep 5 && \
    xvfb-run -a winetricks -q corefonts || true && \
    wineserver -w && \
    chmod -R 777 /root/.wine && \
    rm -rf /tmp/.wine-* /root/.cache

# Import registry (nếu có)
RUN if [ -f /photoshop/Data/PhotoshopCS6.reg ]; then \
    Xvfb :99 -screen 0 1024x768x16 & \
    export DISPLAY=:99 && \
    sleep 2 && \
    wine regedit /S /photoshop/Data/PhotoshopCS6.reg && \
    wineserver -w; \
    fi

COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

EXPOSE 6080 5900

CMD ["/usr/bin/supervisord", "-n", "-c", "/etc/supervisor/conf.d/supervisord.conf"]