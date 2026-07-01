#!/bin/bash
set -e

IMAGE_NAME="xmr-local-node"
CONTAINER_NAME="xmr-local-node"
DATA_DIR="$PWD/data"

mkdir -p "$DATA_DIR"

docker build -t "$IMAGE_NAME" .

docker rm -f "$CONTAINER_NAME" 2>/dev/null || true

docker run -d \
  --name "$CONTAINER_NAME" \
  -p 38081:38081 \
  -p 38082:38082 \
  -v "$DATA_DIR":/root/.bitmonero \
  -v "$DATA_DIR/wallet":/root/wallet \
  "$IMAGE_NAME"

echo "Monero regtest node started in container '$CONTAINER_NAME'"
echo "monerod RPC  : 38081  (Digest: user:pass)"
echo "wallet-rpc   : 38082  (Digest: walletuser:walletpass)"
echo "Data dir : $DATA_DIR"
echo ""
echo "=== 常用命令 ==="
echo "# 查看状态"
echo "curl -u user:pass http://127.0.0.1:38081/json_rpc -d '{\"jsonrpc\":\"2.0\",\"id\":\"0\",\"method\":\"get_info\"}' -H 'Content-Type: application/json'"
echo ""
echo "# 开始挖矿（把地址换成你的钱包地址）"
echo "curl -u user:pass http://127.0.0.1:38081/json_rpc -d '{\"jsonrpc\":\"2.0\",\"id\":\"0\",\"method\":\"start_mining\",\"params\":{\"do_background_mining\":false,\"ignore_battery\":true,\"miner_address\":\"<YOUR_WALLET>\",\"threads_count\":1}}' -H 'Content-Type: application/json'"
echo ""
echo "# 停止挖矿"
echo "curl -u user:pass http://127.0.0.1:38081/json_rpc -d '{\"jsonrpc\":\"2.0\",\"id\":\"0\",\"method\":\"stop_mining\"}' -H 'Content-Type: application/json'"
