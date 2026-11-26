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
- **Live deployment / demo:** TODO — deployed `web/` URL (static host)
- **Demo video (<3 min):** TODO — video URL (rendered locally, real screenshots)
- **Deployed commit:** TODO — commit hash that was deployed
- **Contracts (Aevum Testnet, chain 44005):**
  - PayeeRegistry: TODO
  - EscrowedInvoice: TODO
  - tUSD8 (official): `0x456569838f1d43009A91ebA4263147Afd7233483`
- **Demo transactions (testnet):** TODO — tx hashes, one per step:
  register → verify is a read (no tx) → createInvoice → approve → fundInvoice
  → confirmDelivery (or refundInvoice)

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
