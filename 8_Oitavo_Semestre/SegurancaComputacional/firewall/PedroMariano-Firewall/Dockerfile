FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    iptables squid nginx openssh-server curl iputils-ping netcat-openbsd procps ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY . /lab/
RUN chmod +x /lab/*.sh && mkdir -p /run/sshd \
    && printf 'Laboratorio de firewall: HTTP permitido\n' > /var/www/html/index.html
CMD ["/lab/iniciar.sh"]
