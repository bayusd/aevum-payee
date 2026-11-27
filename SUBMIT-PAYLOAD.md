# DoraHacks Submit Payload — Aevum Builder Challenge #1

**Status: DRAFT — fill the TODOs after deployment, then submit.**
Submit at: https://dorahacks.io/hackathon/qday
Deadline: **11 Dec 2026, 08:00 UTC** (16:00 HKT). Submit early; the portal gets slow at the end.

## Title

**Aevum Payee — Confirmation of Payee + Escrowed tUSD8 Payments**

## Track

**Confirmation of Payee** (solo entry)

## Short description (one-liner)

Check *who* you're paying before you sign — then lock tUSD8 in escrow until
delivery is confirmed. On-chain payee-name verification + escrowed invoice
payments on Aevum Testnet.

## Full description

Crypto payments have no "wrong recipient" undo button: paste one wrong
address and the money is gone. Aevum Payee fixes the two riskiest moments of
a stablecoin payment.

1. **Before you pay — Confirmation of Payee.** A payee registers a
   human-readable name for their address in `PayeeRegistry`. The payer
   verifies `verify(payee, keccak256(expectedName))` before signing.
   MATCH = safe to pay. MISMATCH or NOT REGISTERED = stop. The check is
   advisory in the UI *and* enforced on-chain: `EscrowedInvoice.createInvoice`
   reverts for any unregistered payee.
2. **After you pay — escrow, not blind trust.** The payer funds the invoice
   and tUSD8 sits in the contract, not with the payee. The payer releases it
   with `confirmDelivery` only when the goods/service arrive — and only the
   payer can release, so the payee can never pay themselves. If delivery
   never happens, the payer refunds; un-funded invoices auto-expire.

**What was built (all original code, written in the build window):**
- `PayeeRegistry.sol` — name ↔ address registry, hash verification.
- `EscrowedInvoice.sol` — invoice lifecycle Created → Funded → Released /
  Refunded, with a minimal storage reentrancy guard (Shanghai-safe, no
  transient storage).
- Static web demo (HTML + vanilla JS + viem via CDN, no build step, no
  server): connect wallet → register → verify → create invoice → approve +
  fund → confirm delivery / refund → look up invoice, with explorer links
  for every transaction.
- Foundry test suite (7 tests, incl. full release flow, unregistered-payee
  rejection, payer-only release, refund) — `forge test` green locally.

**Who it's for:** small businesses and freelancers paid in stablecoins, and
anyone sending tUSD8 on Aevum who wants a 10-second check before an
irreversible send.

**Safety:** testnet only, no fees, no admin keys, no upgrade proxy, no
owner withdrawal from escrow. Contract verification is not working yet on
the Aevum explorer (per the starter-kit docs), so addresses + the exact
deployed commit are listed in the README instead.

## Links

- **GitHub repo (public, MIT):** https://github.com/bayusd/aevum-payee
- **Live deployment / demo:** https://bayusd.github.io/aevum-payee/web/
- **Demo video (<3 min):** https://raw.githubusercontent.com/bayusd/aevum-payee/main/demo-video.mp4 (97 s, rendered locally with PIL + ffmpeg + TTS from the real testnet run)
- **Deployed commit:** `d17187983de6c1d38efccbc415ff1d61bf05c32c`
- **Deployed:** 27 Nov 2026 ~23:41 WIB by `0x7853c516E002083Ff808dE545265b5C84A8ad0CE`
- **Contracts (Aevum Testnet, chain 44005):**
  - PayeeRegistry: `0x1c27074bA62cD0f5531faaDf0625e8f62587e05D` — deploy tx
    [`0xa7f9118f…`](https://explorer-test.qday.info/tx/0xa7f9118fc9b915e51099369532b202e3b0f23080c38aaf89b44a0489dd9d238b)
  - EscrowedInvoice: `0xfB7689BF894072c18d11cc83D2b8911bBAA448df` — deploy tx
    [`0xd99bb7e1…`](https://explorer-test.qday.info/tx/0xd99bb7e1a1610179342886e59a3ffea5ad5c51a1a9f51c833cf395d0492dad3e)
  - tUSD8 (official): `0x456569838f1d43009A91ebA4263147Afd7233483`
- **Demo transactions (testnet, all status 1):**
  - `registerPayee("Warung Kilat — Acme Supplies")` (payee `0x5D6631e06a5b23FAD85B1DB1986ae80F78Df381A`):
    [`0x18e2a6c0…`](https://explorer-test.qday.info/tx/0x18e2a6c025d56db19b93c9086738fd407b239dc64c638da09b9124b15d2eb32e)
  - `verify` (read): correct name → true; wrong name → false; unregistered → false.
  - `createInvoice(payee, 2 tUSD8, 604800, "INV-001 — 50kg kopi")` → invoice 0:
    [`0x1b2f047f…`](https://explorer-test.qday.info/tx/0x1b2f047f07da8265b9d985e868ec9db19b6cd7cd22ca8c8726f64bf7b15af519)
  - `approve(escrow, 2 tUSD8)`:
    [`0x87348d27…`](https://explorer-test.qday.info/tx/0x87348d27e6b9e41010f4081d34762e30d1ef96034d0ae84a0fce12f07ca3a27b)
  - `fundInvoice(0)` (→ Funded):
    [`0xf8686747…`](https://explorer-test.qday.info/tx/0xf868674719d4007806f94faf8179b4a6d80d5bf9a3c01482d858fe0cffc92a42)
  - `confirmDelivery(0)` (→ Released, payee +2 tUSD8):
    [`0x71cf5b08…`](https://explorer-test.qday.info/tx/0x71cf5b08892806531d5871d7416c4aa364acd79a4dc2935132fd72bc4baca715)
  - Refund path: `createInvoice(payee, 1 tUSD8, 604800, "INV-002 — refund test")` → invoice 1:
    [`0x1822c3fc…`](https://explorer-test.qday.info/tx/0x1822c3fc86c5e095f107dd51015f31f0f5384c865eb5f5b10b985c19ba336c56);
    `approve(1 tUSD8)`:
    [`0x8c08d3a0…`](https://explorer-test.qday.info/tx/0x8c08d3a0d35b091b9be164ac144d1dc730634a441f5d3f217a88a7e183ae27b1);
    `fundInvoice(1)`:
    [`0x3df072ba…`](https://explorer-test.qday.info/tx/0x3df072ba3ddc923a62a3d00935aee29428207c3dfd7a8dd8b202e8dbfa239b9c);
    `refundInvoice(1)` (→ Refunded):
    [`0xb838d960…`](https://explorer-test.qday.info/tx/0xb838d960d3fe1a28107002a6eafddbf64b45fb4880db546922be618c48bcc90b)

## Team

- Solo: bayusd (GitHub `bayusd`)
- Contact: Telegram `@Masapekecil` · Discord `bayujorsh`

## If the form asks for anything else

- License: MIT
- Built during the build window (16 Nov – 11 Dec 2026); starter kit used as
  docs/reference only (MIT), all code in the repo is original.
- Top-5 live demo: at least one team member must attend the live Demo Day
  call **15 Dec 2026, 06:00 UTC** — pre-recorded video is NOT accepted.
  (Human step — flag to Boss.)
