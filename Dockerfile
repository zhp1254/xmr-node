FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
  && apt-get install -y --no-install-recommends monero curl \
  && rm -rf /var/lib/apt/lists/*

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

VOLUME /root/.bitmonero /root/wallet

# 38081: monerod RPC   38082: wallet-rpc
EXPOSE 38081 38082

ENTRYPOINT ["/entrypoint.sh"]
