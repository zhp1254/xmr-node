#!/bin/bash
set -e

# 1. 启动 monerod (后台)
/usr/bin/monerod \
  --regtest --offline --fixed-difficulty 1 \
  --data-dir /root/.bitmonero \
  --rpc-bind-ip 0.0.0.0 --rpc-bind-port 38081 \
  --confirm-external-bind \
  --rpc-login user:pass \
  --non-interactive &

# 等 monerod RPC 就绪
echo "Waiting for monerod..."
until curl -s --digest -u user:pass http://127.0.0.1:38081/json_rpc \
    -d '{"jsonrpc":"2.0","id":"0","method":"get_info"}' \
    -H 'Content-Type: application/json' 2>/dev/null | grep -q '"status"'; do
  sleep 1
done
echo "monerod ready."

# 2. 若钱包密钥不存在，先用 wallet-cli 生成新钱包，取地址，预挖 200 块
if [ ! -f /root/wallet/mywallet.keys ]; then
  mkdir -p /root/wallet
  echo "Generating new wallet via wallet-cli..."

  # 用 wallet-cli 连接到本地 daemon 生成钱包（创建高度与链同步）
  printf "exit\n" | monero-wallet-cli \
    --mnemonic-language English \
    --generate-new-wallet /root/wallet/mywallet \
    --password "" \
    --daemon-address 127.0.0.1:38081 \
    --daemon-login user:pass \
    --trusted-daemon \
    --log-level 0 2>/dev/null || true

  # 获取钱包主地址（主地址以 4 开头，95 字符）
  WALLET_ADDR=$(printf "address\nexit\n" | monero-wallet-cli \
    --wallet-file /root/wallet/mywallet \
    --password "" \
    --daemon-address 127.0.0.1:38081 \
    --daemon-login user:pass \
    --trusted-daemon \
    --log-level 0 2>/dev/null | grep -oP '4[0-9A-Za-z]{94}' | head -1)
  echo "Wallet address: $WALLET_ADDR"

  # 预挖 200 个块（regtest difficulty=1，速度极快）
  if [ -n "$WALLET_ADDR" ]; then
    echo "Pre-mining to $WALLET_ADDR ..."
    curl -s --digest -u user:pass http://127.0.0.1:38081/start_mining \
      -H 'Content-Type: application/json' \
      -d "{\"miner_address\":\"$WALLET_ADDR\",\"threads_count\":1}" || true
    sleep 8
    curl -s --digest -u user:pass http://127.0.0.1:38081/stop_mining \
      -H 'Content-Type: application/json' || true
    HEIGHT=$(curl -s --digest -u user:pass http://127.0.0.1:38081/json_rpc \
      -d '{"jsonrpc":"2.0","id":"0","method":"get_info"}' \
      -H 'Content-Type: application/json' | grep -oP '"height"\s*:\s*\K[0-9]+')
    echo "Chain height after pre-mining: $HEIGHT"
  fi

  # 删钱包本地缓存，保留 .keys 文件，让 wallet-rpc 从 daemon 重新同步
  rm -f /root/wallet/mywallet
fi

# 3. 启动 wallet-rpc (前台，保持容器存活)
echo "Starting wallet-rpc..."
exec /usr/bin/monero-wallet-rpc \
  --rpc-bind-ip 0.0.0.0 --rpc-bind-port 38082 \
  --confirm-external-bind \
  --rpc-login walletuser:walletpass \
  --wallet-file /root/wallet/mywallet \
  --password "" \
  --daemon-address 127.0.0.1:38081 \
  --daemon-login user:pass \
  --log-level 0 \
  --trusted-daemon
