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
| PayeeRegistry | `TODO — fill after deploy` | — |
| EscrowedInvoice | `TODO — fill after deploy` | — |
| tUSD8 (official) | `0x456569838f1d43009A91ebA4263147Afd7233483` | [explorer](https://explorer-test.qday.info/address/0x456569838f1d43009A91ebA4263147Afd7233483) |

- **Explorer verification:** not working yet on the Aevum testnet explorer
  (per the starter-kit docs), so addresses + the exact deployed commit are
  listed here and in the submission instead of a verified-source link.
- **Demo transactions:** `TODO — tx hashes from the end-to-end testnet run`
- **Deployed from commit:** `TODO`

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
- Live demo: `TODO — deployed web URL`
- Demo video: `TODO — video URL (under 3 min)`
- Contact: Telegram `@Masapekecil` · Discord `bayujorsh`
