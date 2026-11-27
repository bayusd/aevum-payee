# Aevum Payee — Confirmation of Payee + Escrowed tUSD8 Payments

**Aevum Builder Challenge #1 (QDay) — Track: Confirmation of Payee.**
One complete stablecoin payment flow on **Aevum Testnet (chain 44005)** with the
test stablecoin **tUSD8**.

> **Problem:** in crypto payments you paste an address and hope it belongs to
> the person you meant. One wrong character (or one swapped address) and the
> money is gone — there is no "wrong recipient" undo button.
>
> **Fix:** check *who* you're paying **before** you sign, then lock the money
> in escrow until delivery is confirmed. Aevum Payee does both, on-chain.

## How it works

1. **Register** — a payee registers a human-readable name for their address in
   `PayeeRegistry` (`registerPayee`). The name and its `keccak256` hash live
   on-chain.
2. **Verify (Confirmation of Payee)** — before paying, the payer checks
   `verify(payee, keccak256(expectedName))`. MATCH → safe to pay.
   MISMATCH or NOT REGISTERED → stop, do not pay. The demo shows this in red.
3. **Invoice** — the payer creates an invoice in `EscrowedInvoice`
   (`createInvoice`). The contract **refuses** any payee that is not
   registered — the CoP gate is enforced on-chain, not just in the UI.
4. **Fund** — the payer approves tUSD8 and funds the escrow (`fundInvoice`).
   Funds sit in the contract, not with the payee.
5. **Release or refund** — the payer confirms delivery (`confirmDelivery`)
   and the tUSD8 is released to the payee. Only the payer can release — the
   payee cannot pay themselves. If delivery never happens, the payer refunds
   (`refundInvoice`); un-funded invoices auto-expire.

## Contracts (Aevum Testnet, chain 44005)

| Contract | Address | Explorer |
|---|---|---|
| PayeeRegistry | `0x1c27074bA62cD0f5531faaDf0625e8f62587e05D` | [explorer](https://explorer-test.qday.info/address/0x1c27074bA62cD0f5531faaDf0625e8f62587e05D) |
| EscrowedInvoice | `0xfB7689BF894072c18d11cc83D2b8911bBAA448df` | [explorer](https://explorer-test.qday.info/address/0xfB7689BF894072c18d11cc83D2b8911bBAA448df) |
| tUSD8 (official) | `0x456569838f1d43009A91ebA4263147Afd7233483` | [explorer](https://explorer-test.qday.info/address/0x456569838f1d43009A91ebA4263147Afd7233483) |

- **Deployed:** 27 Nov 2026 ~23:41 WIB by `0x7853c516E002083Ff808dE545265b5C84A8ad0CE`
  (faucet-funded testnet wallet). Deploy txs:
  PayeeRegistry `0xa7f9118fc9b915e51099369532b202e3b0f23080c38aaf89b44a0489dd9d238b`,
  EscrowedInvoice `0xd99bb7e1a1610179342886e59a3ffea5ad5c51a1a9f51c833cf395d0492dad3e`.
- **Explorer verification:** not working yet on the Aevum testnet explorer
  (per the starter-kit docs), so addresses + the exact deployed commit are
  listed here and in the submission instead of a verified-source link.
- **Demo transactions:** end-to-end testnet run, 27 Nov 2026 ~23:42–23:47 WIB
  (all status 1, explorer links below):
  - Faucet (Discord `/faucet`): 1 tQDAY + 5 tUSD8 to deployer — tQDAY tx
    [`0x03219701…`](https://explorer-test.qday.info/tx/0x03219701625b2efb37b16343d6ca872870add00121499531a256e66f7dc0e365),
    tUSD8 tx [`0x62195c16…`](https://explorer-test.qday.info/tx/0x62195c16fd31f2e348434287295d111638f7c278bd94079a2cc403177ad8d66d)
    (a second claim brought the deployer to 2 tQDAY + 10 tUSD8).
  - Fund payee gas (0.05 tQDAY deployer → payee):
    [`0x8abef5ec…`](https://explorer-test.qday.info/tx/0x8abef5ec8c27bf6fe8048d9c2602ae40c3db9eedfb617592f914f60a06d0cdfa)
  - `registerPayee("Warung Kilat — Acme Supplies")` (payee `0x5D6631e06a5b23FAD85B1DB1986ae80F78Df381A`):
    [`0x18e2a6c0…`](https://explorer-test.qday.info/tx/0x18e2a6c025d56db19b93c9086738fd407b239dc64c638da09b9124b15d2eb32e)
  - `verify` (read-only): correct name → **true**; wrong name → **false**; unregistered address → **false**.
  - `createInvoice(payee, 2 tUSD8, 604800, "INV-001 — 50kg kopi")` → invoice 0:
    [`0x1b2f047f…`](https://explorer-test.qday.info/tx/0x1b2f047f07da8265b9d985e868ec9db19b6cd7cd22ca8c8726f64bf7b15af519)
  - `approve(escrow, 2 tUSD8)`:
    [`0x87348d27…`](https://explorer-test.qday.info/tx/0x87348d27e6b9e41010f4081d34762e30d1ef96034d0ae84a0fce12f07ca3a27b)
  - `fundInvoice(0)` (status Created → **Funded**, escrow holds 2 tUSD8):
    [`0xf8686747…`](https://explorer-test.qday.info/tx/0xf868674719d4007806f94faf8179b4a6d80d5bf9a3c01482d858fe0cffc92a42)
  - `confirmDelivery(0)` (status Funded → **Released**, payee +2 tUSD8, escrow 0):
    [`0x71cf5b08…`](https://explorer-test.qday.info/tx/0x71cf5b08892806531d5871d7416c4aa364acd79a4dc2935132fd72bc4baca715)
  - Refund path: `createInvoice(payee, 1 tUSD8, 604800, "INV-002 — refund test")` → invoice 1:
    [`0x1822c3fc…`](https://explorer-test.qday.info/tx/0x1822c3fc86c5e095f107dd51015f31f0f5384c865eb5f5b10b985c19ba336c56);
    `approve(1 tUSD8)`:
    [`0x8c08d3a0…`](https://explorer-test.qday.info/tx/0x8c08d3a0d35b091b9be164ac144d1dc730634a441f5d3f217a88a7e183ae27b1);
    `fundInvoice(1)`:
    [`0x3df072ba…`](https://explorer-test.qday.info/tx/0x3df072ba3ddc923a62a3d00935aee29428207c3dfd7a8dd8b202e8dbfa239b9c);
    `refundInvoice(1)` (status Funded → **Refunded**, deployer back to 8 tUSD8):
    [`0xb838d960…`](https://explorer-test.qday.info/tx/0xb838d960d3fe1a28107002a6eafddbf64b45fb4880db546922be618c48bcc90b)
- **Deployed from commit:** `d17187983de6c1d38efccbc415ff1d61bf05c32c` (tree deployed to testnet 27 Nov 2026 ~23:41 WIB)

## Architecture

```
                ┌─────────────────────┐
  payer ───────►│  web demo (static,  │
  (browser +    │  viem via CDN, no   │
   wallet)      │  build step)        │
                └──────┬──────────────┘
                       │ eth calls / txs (chain 44005)
        ┌──────────────┼───────────────────┐
        ▼              ▼                   ▼
 PayeeRegistry   EscrowedInvoice        tUSD8 ERC-20
 (name ↔ addr,   (invoice lifecycle,    (official,
  verify hash)    escrow, release/       6 decimals)
                  refund)
```

- **Solidity 0.8.20, EVM version Shanghai** (Aevum has no Cancun opcodes).
  No OpenZeppelin transient-storage contracts; the reentrancy guard is a
  plain storage lock.
- **Frontend:** static HTML + vanilla JS + viem (ESM from CDN). No build
  step, no server, no API keys. Open `web/index.html` via any static host.
- **No fees, no admin keys, no upgrade proxy.** The contracts hold only the
  tUSD8 escrowed for open invoices.

## Users

- **Small businesses / freelancers** paid in stablecoins: the payer verifies
  the supplier's name on-chain before sending an invoice payment.
- **Marketplaces / DAOs** paying contributors: the CoP check stops payments
  to a mistyped or substituted address; escrow stops paying for undelivered work.
- **Anyone sending tUSD8 on Aevum:** the 10-second check before the irreversible send.

## Setup

### Prerequisites

- Foundry (`forge`, `cast`) — `curl -L https://foundry.paradigm.xyz | bash && foundryup`
- A fresh **testnet-only** wallet (never reuse a mainnet key).
- tQDAY (gas) + tUSD8 from the faucet: https://faucet.qday.info
  (or the QDay Discord `/faucet` — 1 tQDAY + 5 tUSD8, once per Discord
  account/address; the web faucet needs no mainnet balance per the FAQ).

### Run the tests (no network needed)

```bash
cd contracts
forge install foundry-rs/forge-std   # once
forge test -vv
```

### Deploy to Aevum Testnet

```bash
cast wallet import aevum-deployer --interactive   # paste TEST wallet key only
cast wallet address --account aevum-deployer      # fund this address at faucet.qday.info
forge script script/Deploy.s.sol:Deploy \
  --rpc-url https://rpc-test.qday.info \
  --account aevum-deployer --sender <DEPLOYER_ADDRESS> \
  --broadcast --legacy
```

Note the `--legacy` flag: Aevum sends legacy (type 0) transactions, like
QDay's own faucet (starter-kit docs, "Differences from Ethereum").
Then paste the two deployed addresses into `web/config.js`
(`payeeRegistry`, `escrowedInvoice`).

### Run the demo locally

```bash
cd web
python3 -m http.server 8000
# open http://127.0.0.1:8000 — connect a wallet, switch to Aevum Testnet (44005)
```

### End-to-end demo script (also the demo-video script)

1. Connect wallet (funded with tQDAY + tUSD8 from the faucet).
2. Register payee name, e.g. "Warung Kilat — Acme Supplies".
3. Verify the payee: correct name → **MATCH**; wrong name → **MISMATCH** (stop).
4. Create invoice for 10 tUSD8, memo "INV-001 — 50kg kopi".
5. Approve tUSD8 → fund escrow (balance moves into the contract).
6. Look up the invoice → status **Funded**.
7. Confirm delivery → status **Released**, payee balance +10 tUSD8.
   (Alternative path: refund → payer gets the escrow back.)

## Safety notes

- Testnet only. tUSD8/tQDAY have no value.
- The CoP check is advisory in the UI **and** enforced in `createInvoice`
  (unregistered payee reverts). It cannot prove a name belongs to a real-world
  person — it proves the address owner registered that name on-chain.
- `confirmDelivery` is payer-only; escrow has no owner withdrawal.
- Never commit a private key or `.env` — the repo contains no secrets.

## Credits / licenses

- Built during the Aevum Builder Challenge #1 build window (16 Nov – 11 Dec 2026).
- Starter kit (MIT) by QDay: https://aevum-starter-kit.vercel.app/docs —
  used as documentation/reference only; all contract and frontend code in
  this repo is original work written for this challenge.
- viem (MIT) via CDN; Foundry / forge-std (MIT/Apache-2.0) for tests.
- License of this repo: **MIT** (see `LICENSE`).

## Submission

- Challenge: https://dorahacks.io/hackathon/qday
- Track: Confirmation of Payee · Solo entry
- Live demo: https://bayusd.github.io/aevum-payee/web/
- Demo video: https://raw.githubusercontent.com/bayusd/aevum-payee/main/demo-video.mp4 (97 s, rendered locally with PIL + ffmpeg + TTS from the real testnet run)
- Contact: Telegram `@Masapekecil` · Discord `bayujorsh`
