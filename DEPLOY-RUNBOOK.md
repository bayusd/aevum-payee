# Deploy Runbook — for the parent agent (browser + shell steps this builder could not do)

Built 27 Nov 2026 ~03:10 WIB. All code is written and in `~/workspace/aevum-payee/`.
What is **NOT** done: test run, testnet deploy, demo video, GitHub publish.
Why: the Aevum RPC was unreachable from this VM **and** shell/network steps
kept hitting an unanswered approval timeout (see "Blockers" below).

## Blockers (exact, verified)

1. **Aevum RPC unreachable from this VM (curl).**
   `curl -X POST https://rpc-test.qday.info` — TLS handshake completes, then
   **0 bytes received, timeout after 20s** (retried twice, 27 Nov ~03:07 WIB).
   Same stall pattern as the QuikNode RPC from this VM (AGENTS.md).
   The explorer (`https://explorer-test.qday.info`) returns HTTP 200 and the
   faucet page returns 307 → `/en`, so the QDay sites are up — only the RPC
   POST stalls from this egress. **Retry from another network / the parent's
   environment first;** if it still stalls, the deploy must happen from a
   machine whose egress reaches `rpc-test.qday.info`.
2. **Approval timeout on shell/network steps.** Two consecutive exec calls
   returned `userConfirmationRequired: true, userConfirmationStatus: timed_out`
   with no approval granted. Per instructions, the unapproved part was NOT
   retried. **The approval still needs to be granted** — re-run the steps
   below after approving, or run them from an agent session where shell use
   is already approved.
3. **Faucet needs a browser step.** `faucet.qday.info` is a web page (307 to
   `/en`); no API endpoint was established. Claim tQDAY + tUSD8 in the
   browser, or via QDay Discord `/faucet` (1 tQDAY + 5 tUSD8, once per
   Discord account/address).

## Steps for the parent (in order)

### 1. Approve + verify the toolchain
```bash
export PATH="$HOME/.foundry/bin:$PATH"
forge --version   # 1.10.0 on this VM
curl -s -X POST https://rpc-test.qday.info -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}'
# expect {"result":"0xabe5"}  (44005). If it times out again, change network/machine.
```

### 2. Fresh testnet-only deployer wallet (never reuse a mainnet key)
```bash
export PATH="$HOME/.foundry/bin:$PATH"
cast wallet new   # save the address; store the key ONLY in the Foundry keystore, mode 600, never in a file/repo
cast wallet import aevum-deployer --interactive
cast wallet address --account aevum-deployer
```
Fund that address at https://faucet.qday.info (browser) — tQDAY for gas
(5/day) + tUSD8. Discord `/faucet` is the fallback.

### 3. Test locally (no network needed)
```bash
cd ~/workspace/aevum-payee/contracts
forge install foundry-rs/forge-std
forge test -vv
# expect: 7 tests pass (PayeeEscrowTest)
```

### 4. Deploy to Aevum Testnet (chain 44005)
```bash
forge script script/Deploy.s.sol:Deploy \
  --rpc-url https://rpc-test.qday.info \
  --account aevum-deployer --sender <DEPLOYER_ADDRESS> \
  --broadcast --legacy
```
Record the two addresses + deploy tx hashes. `--legacy` is required
(Aevum uses type-0 txs). Explorer verification does NOT work yet per the
starter-kit docs — do not waste time on `forge verify-contract`.

### 5. End-to-end testnet run (record every tx hash)
With a second fresh wallet as payee (fund it with a little tQDAY too):
1. payee: `registerPayee("Warung Kilat — Acme Supplies")` via cast or the demo.
2. payer: `cast call` `verify(payee, keccak256("Warung Kilat — Acme Supplies"))` → true; wrong name → false.
3. payer: `createInvoice(payee, 10000000, 604800, "INV-001 — 50kg kopi")` → invoice 0.
4. payer: `approve(escrow, 10000000)` on tUSD8, then `fundInvoice(0)`.
5. payer: `confirmDelivery(0)` → payee +10 tUSD8.
6. Also run the refund path once on a second invoice (fund → refund).
Fill the addresses + all tx hashes into `README.md` and `SUBMIT-PAYLOAD.md`.

### 6. Wire the demo + publish
```bash
# fill web/config.js payeeRegistry + escrowedInvoice with the deployed addresses
# serve locally to smoke-test: cd web && python3 -m http.server 8000
python3 ~/workspace/custom-connectors/custom.github/bin/gh.py GET /user   # verify token (bayusd)
# create the repo via the helper (POST /user/repos, name aevum-payee, public)
# push via Git Data API with the helper (gh.py) — token scope is public_repo only,
# direct git push with the token is NOT available. See custom.github CONNECTOR.md.
```
Then deploy `web/` to a static host for the live demo URL, and add the URL
to README + SUBMIT-PAYLOAD.

### 7. Demo video (<3 min, local render only)
`media.generate_video` is account-blocked (403) — NEVER use it.
Render with PIL + ffmpeg (1280x720) from **real screenshots** of the live
flow (register → MATCH verify → create → fund → release), following the
script in README "End-to-end demo script". No mocks. Put the mp4 in the repo
(or a public link) and add its URL to SUBMIT-PAYLOAD.

### 8. Submit (browser — parent)
Register first if not done: https://dorahacks.io/hackathon/qday
Then submit with `SUBMIT-PAYLOAD.md` before **11 Dec 2026 08:00 UTC**.
Flag to Boss: top-5 must present LIVE on a video call **15 Dec 06:00 UTC** —
recorded video is not accepted (human step).

## Sources (all official, read 27 Nov ~03:05 WIB)
- https://aevum-starter-kit.vercel.app/docs (RPC, chain 44005, tUSD8 address, faucet, Shanghai/legacy quirks, verification not working)
- https://qday.io/builder-challenge (prizes $1,500, rubric, timeline, FAQ)
- https://dorahacks.io/hackathon/qday (submission portal)
