# XMR 本地链（regtest）

## 启动

```bash
cd xmr-local
./start-xmr-local.sh
```

- 容器名：`xmr-local-node`
- monerod RPC 端口：`38081`（认证：Digest auth，`user:pass`）
- wallet-rpc 端口：`38082`（认证：Digest auth，`walletuser:walletpass`）
- 模式：`fakechain`（完全离线，难度固定为 1）

> 首次启动时会自动生成钱包并预挖数块，约需 30 秒完成初始化。

---

## 测试钱包

> ⚠️ 仅用于本地 regtest，切勿在主网使用。每次重建容器并清空 `./data` 目录后，钱包会重新生成，以下信息会变化。

| 项目     | 值                                                                                                                                                                                |
| -------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 主地址   | `4AYawfgAfzqQhWMg84RC3eVLz9Vo4vLi5jjAX6qUkszVPLXemo8aSHqRmbGtU7E4t75gfx3JTXWXdNFrzqFWKetaBnEkCHo`                                                                                 |
| 助记词   | `hybrid jetting midst brunt tuition ringing unlikely eden keep loincloth cell toxic hinder puck until never number jigsaw inundate ostrich espionage sneeze tissue unsafe unsafe` |
| View Key | `274f93ad81c5fe258bce32c024f52fc7f96021fa5d5168f65ed4485d3c7fb809`                                                                                                                |
| 密码     | （空）                                                                                                                                                                            |
| 钱包文件 | 容器内 `/root/wallet/mywallet`，宿主机 `./data/wallet/mywallet`                                                                                                                   |

> 主地址以 `4` 开头（95位），才能用于挖矿。子地址（以 `8` 开头）不支持 `start_mining`。

---

## 常用命令

### 查看节点状态

```bash
curl -s --digest -u user:pass http://127.0.0.1:38081/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"get_info"}' \
  -H 'Content-Type: application/json'
```

### 开始挖矿（出块）

把 `<YOUR_WALLET>` 换成你的 XMR 钱包地址：

```bash
curl -s --digest -u user:pass http://127.0.0.1:38081/start_mining \
  -d '{"miner_address":"4AYawfgAfzqQhWMg84RC3eVLz9Vo4vLi5jjAX6qUkszVPLXemo8aSHqRmbGtU7E4t75gfx3JTXWXdNFrzqFWKetaBnEkCHo","threads_count":1,"do_background_mining":false,"ignore_battery":true}' \
  -H 'Content-Type: application/json'
```

### 查看挖矿状态

```bash
curl -s --digest -u user:pass http://127.0.0.1:38081/mining_status
```

### 停止挖矿（停止出块）

```bash
curl -s --digest -u user:pass http://127.0.0.1:38081/stop_mining
```

### 查询区块高度（快捷）

```bash
curl -s --digest -u user:pass http://127.0.0.1:38081/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"get_info"}' \
  -H 'Content-Type: application/json' | python3 -c \
  "import sys,json; d=json.load(sys.stdin)['result']; print('height:', d['height'], '| difficulty:', d['difficulty'])"
```

### 查询指定高度的区块

```bash
curl -s --digest -u user:pass http://127.0.0.1:38081/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"get_block","params":{"height":1}}' \
  -H 'Content-Type: application/json'
```

### 查询交易池

```bash
curl -s --digest -u user:pass http://127.0.0.1:38081/get_transaction_pool \
  -H 'Content-Type: application/json'
```

### 查询地址余额

> Monero 的余额查询必须通过 **wallet-rpc**（端口 38082），daemon 本身不支持余额查询（隐私设计）。

```bash
# 1. 刷新钱包（同步最新区块）
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"refresh"}' \
  -H 'Content-Type: application/json'

# 2. 查询余额（balance 为总余额，unlocked_balance 为可用余额，单位 piconero，除以 1e12 得 XMR）
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"get_balance","params":{"account_index":0}}' \
  -H 'Content-Type: application/json'
```

> 注意：coinbase 挖矿奖励需要 **60 个块确认**后才会出现在 `unlocked_balance` 中。在此之前 `balance` 有值但 `unlocked_balance` 为 0。

### 转账

> 需要 `unlocked_balance` 有足够余额。`amount` 单位为 piconero（1 XMR = 1,000,000,000,000）。

```bash
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{
    "jsonrpc": "2.0",
    "id": "0",
    "method": "transfer",
    "params": {
      "destinations": [
        {"amount": 1000000000000, "address": "<目标地址>"}
      ],
      "account_index": 0,
      "priority": 0,
      "ring_size": 11,
      "get_tx_key": true
    }
  }' \
  -H 'Content-Type: application/json'
```

### 子地址

Monero 子地址以 `8` 开头，同一钱包下可生成多个，共用同一套 spend/view key，无需额外备份。

> ⚠️ 子地址**不能**作为 `start_mining` 的挖矿目标，只有主地址（`4` 开头）才行。

```bash
# 生成子地址
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"create_address","params":{"account_index":0,"label":"收款用途1"}}' \
  -H 'Content-Type: application/json'

# 查看所有地址（含子地址）
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"get_address","params":{"account_index":0}}' \
  -H 'Content-Type: application/json'

# 转账到子地址（与普通转账写法相同，destinations 填子地址即可）
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{
    "jsonrpc":"2.0","id":"0","method":"transfer",
    "params":{
      "destinations":[{"amount":1000000000000,"address":"85o8Tzsen1DWabtQGn9bD6F58cqUTYQ5a7hshScDgTEniBQChaCtNoVGimagsQ4EHRLQJLWsxVFqzZNK2SBAPJqZP5jMgwQ"}],
      "account_index":0,
      "ring_size":11
    }
  }' \
  -H 'Content-Type: application/json'
```

### 查询私钥

```bash
# spend key（花费私钥，能动钱）
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"query_key","params":{"key_type":"spend_key"}}' \
  -H 'Content-Type: application/json'

# view key（只读，不能转账）
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"query_key","params":{"key_type":"view_key"}}' \
  -H 'Content-Type: application/json'

# 助记词（完整备份，含 spend key）
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"query_key","params":{"key_type":"mnemonic"}}' \
  -H 'Content-Type: application/json'
```

### 查看历史转账记录

```bash
curl -s --digest -u walletuser:walletpass http://127.0.0.1:38082/json_rpc \
  -d '{"jsonrpc":"2.0","id":"0","method":"get_transfers","params":{"in":true,"out":true,"pending":true}}' \
  -H 'Content-Type: application/json'
```

### 停止 / 启动容器

```bash
docker stop xmr-local-node
docker start xmr-local-node
```

### 查看日志

```bash
docker logs -f xmr-local-node
```

---

## 说明

| 参数                   | 值                                        |
| ---------------------- | ----------------------------------------- |
| `--regtest`            | 私有链模式（fakechain）                   |
| `--offline`            | 不连接任何对等节点                        |
| `--fixed-difficulty 1` | 难度固定为 1，瞬间出块                    |
| block_reward           | ~35184 XMR/块                             |
| 数据目录               | `./data`（挂载到容器 `/root/.bitmonero`） |
| 钱包目录               | `./data/wallet`（挂载到 `/root/wallet`）  |
