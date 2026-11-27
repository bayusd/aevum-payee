# Aevum Payee — Deploy + E2E Result (27 Nov 2026)

**Status: DEPLOYED + E2E VERIFIED. BUIDL submit pending (parent does it via browser).**
Deadline: **11 Dec 2026 08:00 UTC**. Challenge: https://dorahacks.io/hackathon/qday

## Faucet (unblocked by Boss, Discord account switch)

Boss re-claimed via QDay Discord `/faucet` (older Discord account) 27 Nov ~23:37 WIB.
Bot replied: "Sent 1 tQDAY + 5 tUSD8 to 0x7853…". Verified on-chain the deployer
held **2 tQDAY + 10 tUSD8** (a second claim had landed earlier):
- tQDAY tx: https://explorer-test.qday.info/tx/0x03219701625b2efb37b16343d6ca872870add00121499531a256e66f7dc0e365
- tUSD8 tx: https://explorer-test.qday.info/tx/0x62195c16fd31f2e348434287295d111638f7c278bd94079a2cc403177ad8d66d

## Deployment (27 Nov 2026 ~23:41 WIB, chain 44005)

Deployer: `0x7853c516E002083Ff808dE545265b5C84A8ad0CE` (testnet-only wallet).
Command: `forge script script/Deploy.s.sol:Deploy --rpc-url https://rpc-test.qday.info --account aevum-deployer --sender 0x7853… --broadcast --legacy`
Gas used total: 1,553,412 (est. 2,020,101) at 1 gwei ≈ 0.00155 tQDAY.

| Contract | Address | Deploy tx |
|---|---|---|
| PayeeRegistry | `0x1c27074bA62cD0f5531faaDf0625e8f62587e05D` | [0xa7f9118f…](https://explorer-test.qday.info/tx/0xa7f9118fc9b915e51099369532b202e3b0f23080c38aaf89b44a0489dd9d238b) |
| EscrowedInvoice | `0xfB7689BF894072c18d11cc83D2b8911bBAA448df` | [0xd99bb7e1…](https://explorer-test.qday.info/tx/0xd99bb7e1a1610179342886e59a3ffea5ad5c51a1a9f51c833cf395d0492dad3e) |
| tUSD8 (official) | `0x456569838f1d43009A91ebA4263147Afd7233483` | — |

Both addresses match the pre-computed deterministic predictions exactly.
On-chain code verified: PayeeRegistry 1,997 bytes, EscrowedInvoice 4,582 bytes.
Deployed from commit: `d17187983de6c1d38efccbc415ff1d61bf05c32c`.

## End-to-end testnet run (27 Nov 2026 ~23:42–23:47 WIB, all status 1)

Payee: `0x5D6631e06a5b23FAD85B1DB1986ae80F78Df381A` ("Warung Kilat — Acme Supplies").

| Step | Call | Tx |
|---|---|---|
| Fund payee gas (0.05 tQDAY) | transfer | [0x8abef5ec…](https://explorer-test.qday.info/tx/0x8abef5ec8c27bf6fe8048d9c2602ae40c3db9eedfb617592f914f60a06d0cdfa) |
| Register payee | `registerPayee("Warung Kilat — Acme Supplies")` | [0x18e2a6c0…](https://explorer-test.qday.info/tx/0x18e2a6c025d56db19b93c9086738fd407b239dc64c638da09b9124b15d2eb32e) |
| Verify (read) | correct name → **true**; wrong name → **false**; unregistered → **false** | — (no tx) |
| Create invoice 0 (2 tUSD8) | `createInvoice(payee, 2000000, 604800, "INV-001 — 50kg kopi")` | [0x1b2f047f…](https://explorer-test.qday.info/tx/0x1b2f047f07da8265b9d985e868ec9db19b6cd7cd22ca8c8726f64bf7b15af519) |
| Approve 2 tUSD8 | `approve(escrow, 2000000)` | [0x87348d27…](https://explorer-test.qday.info/tx/0x87348d27e6b9e41010f4081d34762e30d1ef96034d0ae84a0fce12f07ca3a27b) |
| Fund invoice 0 | `fundInvoice(0)` → status **Funded**, escrow 2 tUSD8 | [0xf8686747…](https://explorer-test.qday.info/tx/0xf868674719d4007806f94faf8179b4a6d80d5bf9a3c01482d858fe0cffc92a42) |
| Confirm delivery | `confirmDelivery(0)` → status **Released**, payee +2 tUSD8, escrow 0 | [0x71cf5b08…](https://explorer-test.qday.info/tx/0x71cf5b08892806531d5871d7416c4aa364acd79a4dc2935132fd72bc4baca715) |
| Create invoice 1 (1 tUSD8) | `createInvoice(payee, 1000000, 604800, "INV-002 — refund test")` | [0x1822c3fc…](https://explorer-test.qday.info/tx/0x1822c3fc86c5e095f107dd51015f31f0f5384c865eb5f5b10b985c19ba336c56) |
| Approve 1 tUSD8 | `approve(escrow, 1000000)` | [0x8c08d3a0…](https://explorer-test.qday.info/tx/0x8c08d3a0d35b091b9be164ac144d1dc730634a441f5d3f217a88a7e183ae27b1) |
| Fund invoice 1 | `fundInvoice(1)` → **Funded** | [0x3df072ba…](https://explorer-test.qday.info/tx/0x3df072ba3ddc923a62a3d00935aee29428207c3dfd7a8dd8b202e8dbfa239b9c) |
| Refund invoice 1 | `refundInvoice(1)` → status **Refunded**, deployer back to 8 tUSD8 | [0xb838d960…](https://explorer-test.qday.info/tx/0xb838d960d3fe1a28107002a6eafddbf64b45fb4880db546922be618c48bcc90b) |

Final balances: deployer 8 tUSD8 + ~1.95 tQDAY; payee 2 tUSD8 + ~0.049 tQDAY; escrow 0 tUSD8.

## Live demo + video

- **Live demo:** https://bayusd.github.io/aevum-payee/web/ (GitHub Pages, root source; demo at `/web/`, config.js wired to the deployed addresses — verified HTTP 200)
- **Demo video:** https://raw.githubusercontent.com/bayusd/aevum-payee/main/demo-video.mp4 (97 s, 1280×720, 1.8 MB — rendered locally with PIL + ffmpeg + TTS from the real testnet run; script in `video/render.py`)
- **Repo:** https://github.com/bayusd/aevum-payee (public, MIT)

## BUIDL submit payload

Ready in `SUBMIT-PAYLOAD.md` (title, track, descriptions, all links, all tx hashes).
Submit at https://dorahacks.io/hackathon/qday before **11 Dec 2026 08:00 UTC**.
Registration already done (Jabrik78, solo). Contact: Telegram `@Masapekecil` · Discord `bayujorsh`.

⚠️ **Flag for Boss (human step, only if top-5):** live Demo Day call **15 Dec 2026 06:00 UTC** — pre-recorded video is NOT accepted.

## Notes / gotchas fixed during this run

- `cast wallet import --interactive` and keystore password prompts need a TTY
  (`/dev/tty` missing in exec → "No such device or address"). Fixed with a PTY
  wrapper (`~/workspace/pty-run.py`) + keystore v3 files generated in Python
  (scrypt n=262144 + AES-128-CTR via pycryptodome in `~/workspace/pylibs`).
  Keystore password saved mode 600 at `~/.foundry/keystore-pw`.
- `cast send` in Foundry 1.10 takes `--from`, not `--sender`.
- GitHub Pages API only allows source path `/` or `/docs` — demo served at `/web/`.
- TTS `--format wav` output has an ID3 tag prepended before RIFF — stripped in
  `video/render.py` before ffprobe/ffmpeg ingest.
- `forge script` broadcast file: `contracts/broadcast/Deploy.s.sol/44005/run-latest.json`.
