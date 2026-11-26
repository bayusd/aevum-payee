// Aevum Payee — frontend logic (viem via CDN, no build step).
// Static demo for Aevum Builder Challenge #1, Confirmation of Payee track.
import { createWalletClient, createPublicClient, custom, http, parseUnits, formatUnits, keccak256, toBytes } from "https://esm.sh/viem@2.30.0";
import { CONFIG } from "./config.js";

const AEVUM = {
  id: 44005,
  name: "Aevum Testnet",
  nativeCurrency: { name: "tQDAY", symbol: "tQDAY", decimals: 18 },
  rpcUrls: { default: { http: [CONFIG.rpcUrl] } },
  blockExplorers: { default: { name: "Aevum Explorer", url: CONFIG.explorer } },
};

const REGISTRY_ABI = [
  { name: "registerPayee", type: "function", stateMutability: "nonpayable", inputs: [{ name: "name", type: "string" }], outputs: [] },
  { name: "lookup", type: "function", stateMutability: "view", inputs: [{ name: "payee", type: "address" }], outputs: [{ type: "string" }, { type: "bytes32" }, { type: "uint64" }, { type: "bool" }] },
  { name: "isRegistered", type: "function", stateMutability: "view", inputs: [{ name: "payee", type: "address" }], outputs: [{ type: "bool" }] },
  { name: "verify", type: "function", stateMutability: "view", inputs: [{ name: "payee", type: "address" }, { name: "expectedNameHash", type: "bytes32" }], outputs: [{ type: "bool" }] },
];

const ESCROW_ABI = [
  { name: "createInvoice", type: "function", stateMutability: "nonpayable", inputs: [{ name: "payee", type: "address" }, { name: "amount", type: "uint256" }, { name: "expirySeconds", type: "uint256" }, { name: "memo", type: "string" }], outputs: [{ name: "invoiceId", type: "uint256" }] },
  { name: "fundInvoice", type: "function", stateMutability: "nonpayable", inputs: [{ name: "invoiceId", type: "uint256" }], outputs: [] },
  { name: "confirmDelivery", type: "function", stateMutability: "nonpayable", inputs: [{ name: "invoiceId", type: "uint256" }], outputs: [] },
  { name: "refundInvoice", type: "function", stateMutability: "nonpayable", inputs: [{ name: "invoiceId", type: "uint256" }], outputs: [] },
  { name: "getInvoice", type: "function", stateMutability: "view", inputs: [{ name: "invoiceId", type: "uint256" }], outputs: [{ name: "payer", type: "address" }, { name: "payee", type: "address" }, { name: "amount", type: "uint256" }, { name: "createdAt", type: "uint64" }, { name: "expiresAt", type: "uint64" }, { name: "status", type: "uint8" }, { name: "memo", type: "string" }] },
  { name: "nextInvoiceId", type: "function", stateMutability: "view", inputs: [], outputs: [{ type: "uint256" }] },
];

const ERC20_ABI = [
  { name: "approve", type: "function", stateMutability: "nonpayable", inputs: [{ name: "spender", type: "address" }, { name: "amount", type: "uint256" }], outputs: [{ type: "bool" }] },
  { name: "balanceOf", type: "function", stateMutability: "view", inputs: [{ name: "account", type: "address" }], outputs: [{ type: "uint256" }] },
];

const $ = (id) => document.getElementById(id);
const logEl = $("log");
function log(msg) { logEl.textContent += "\n" + msg; logEl.scrollTop = logEl.scrollHeight; }
function txLink(hash) { return `${CONFIG.explorer}/tx/${hash}`; }
const STATUS = ["Created", "Funded", "Released", "Refunded"];

const publicClient = createPublicClient({ chain: AEVUM, transport: http() });
let walletClient = null;
let account = null;

$("addrLine").textContent = `PayeeRegistry ${CONFIG.payeeRegistry} · EscrowedInvoice ${CONFIG.escrowedInvoice}`;
$("contracts").textContent = `chain 44005 · registry ${CONFIG.payeeRegistry} · escrow ${CONFIG.escrowedInvoice}`;

async function connect() {
  if (!window.ethereum) { alert("No wallet found. Install MetaMask or another EIP-1193 wallet."); return; }
  walletClient = createWalletClient({ chain: AEVUM, transport: custom(window.ethereum) });
  const [addr] = await walletClient.requestAddresses();
  account = addr;
  const chainId = await publicClient.getChainId();
  $("netStatus").innerHTML = `Connected: <span class="mono">${addr}</span> · chain ${chainId} ${chainId === 44005 ? '<span class="ok">✓ Aevum Testnet</span>' : '<span class="bad">✗ switch to chain 44005</span>'}`;
  const bal = await publicClient.getBalance({ address: addr });
  log(`Connected ${addr} · tQDAY balance ${formatUnits(bal, 18)} · chain ${chainId}`);
  const tBal = await publicClient.readContract({ address: CONFIG.tusd8, abi: ERC20_ABI, functionName: "balanceOf", args: [addr] });
  log(`tUSD8 balance: ${formatUnits(tBal, 6)}`);
}

$("connectBtn").onclick = connect;
$("addChainBtn").onclick = async () => {
  if (!window.ethereum) return alert("No wallet found.");
  await window.ethereum.request({ method: "wallet_addEthereumChain", params: [{ chainId: "0xabe5", chainName: AEVUM.name, nativeCurrency: AEVUM.nativeCurrency, rpcUrls: [CONFIG.rpcUrl], blockExplorerUrls: [CONFIG.explorer] }] });
  log("Aevum Testnet (44005, 0xabe5) added to wallet.");
};

function needAccount() { if (!account) { alert("Connect your wallet first."); return false; } return true; }

$("registerBtn").onclick = async () => {
  if (!needAccount()) return;
  const name = $("regName").value.trim();
  if (!name) return alert("Enter a payee name.");
  const hash = await walletClient.writeContract({ account, address: CONFIG.payeeRegistry, abi: REGISTRY_ABI, functionName: "registerPayee", args: [name] });
  $("regResult").innerHTML = `Submitted: <a href="${txLink(hash)}" target="_blank" rel="noopener">${hash}</a>`;
  log(`registerPayee("${name}") tx ${hash}`);
  await publicClient.waitForTransactionReceipt({ hash });
  log("Payee registered ✓");
};

$("verifyBtn").onclick = async () => {
  const addr = $("verifyAddr").value.trim();
  const name = $("verifyName").value.trim();
  if (!addr || !name) return alert("Enter both address and expected name.");
  const [regName, , , registered] = await publicClient.readContract({ address: CONFIG.payeeRegistry, abi: REGISTRY_ABI, functionName: "lookup", args: [addr] });
  const match = await publicClient.readContract({ address: CONFIG.payeeRegistry, abi: REGISTRY_ABI, functionName: "verify", args: [addr, keccak256(toBytes(name))] });
  $("verifyResult").innerHTML = registered
    ? (match ? `<span class="ok">✓ MATCH</span> — ${addr} is registered as “${regName}”. Safe to pay.` : `<span class="bad">✗ MISMATCH</span> — ${addr} is registered as “${regName}”, NOT “${name}”. DO NOT PAY.`)
    : `<span class="bad">✗ NOT REGISTERED</span> — ${addr} has no payee name on-chain. DO NOT PAY.`;
  log(`verify(${addr}, "${name}") → registered=${registered} match=${match}`);
};

$("createBtn").onclick = async () => {
  if (!needAccount()) return;
  const payee = $("invPayee").value.trim();
  const amount = parseUnits($("invAmount").value || "0", 6);
  const memo = $("invMemo").value.trim() || "invoice";
  const expiry = BigInt(Number($("invExpiry").value || 7) * 86400);
  const registered = await publicClient.readContract({ address: CONFIG.payeeRegistry, abi: REGISTRY_ABI, functionName: "isRegistered", args: [payee] });
  if (!registered) { $("createResult").innerHTML = `<span class="bad">Payee is not registered — invoice blocked by the contract's Confirmation-of-Payee gate.</span>`; return; }
  const hash = await walletClient.writeContract({ account, address: CONFIG.escrowedInvoice, abi: ESCROW_ABI, functionName: "createInvoice", args: [payee, amount, expiry, memo] });
  $("createResult").innerHTML = `Submitted: <a href="${txLink(hash)}" target="_blank" rel="noopener">${hash}</a>`;
  log(`createInvoice(payee=${payee}, amount=${formatUnits(amount, 6)} tUSD8, memo="${memo}") tx ${hash}`);
  const rc = await publicClient.waitForTransactionReceipt({ hash });
  log(`Invoice created ✓ (block ${rc.blockNumber}). Use the next invoice ID shown by lookup, or read nextInvoiceId.`);
};

async function invoiceAmount(id) {
  const inv = await publicClient.readContract({ address: CONFIG.escrowedInvoice, abi: ESCROW_ABI, functionName: "getInvoice", args: [BigInt(id)] });
  return inv.amount;
}

$("approveBtn").onclick = async () => {
  if (!needAccount()) return;
  const id = $("fundId").value;
  const amount = await invoiceAmount(id);
  const hash = await walletClient.writeContract({ account, address: CONFIG.tusd8, abi: ERC20_ABI, functionName: "approve", args: [CONFIG.escrowedInvoice, amount] });
  $("fundResult").innerHTML = `Approve submitted: <a href="${txLink(hash)}" target="_blank" rel="noopener">${hash}</a>`;
  log(`approve(escrow, ${formatUnits(amount, 6)} tUSD8) tx ${hash}`);
  await publicClient.waitForTransactionReceipt({ hash });
  log("Approved ✓ — now fund the escrow.");
};

$("fundBtn").onclick = async () => {
  if (!needAccount()) return;
  const id = BigInt($("fundId").value);
  const hash = await walletClient.writeContract({ account, address: CONFIG.escrowedInvoice, abi: ESCROW_ABI, functionName: "fundInvoice", args: [id] });
  $("fundResult").innerHTML = `Fund submitted: <a href="${txLink(hash)}" target="_blank" rel="noopener">${hash}</a>`;
  log(`fundInvoice(${id}) tx ${hash}`);
  await publicClient.waitForTransactionReceipt({ hash });
  log("Escrow funded ✓ — tUSD8 is locked until delivery is confirmed or refunded.");
};

$("releaseBtn").onclick = async () => {
  if (!needAccount()) return;
  const id = BigInt($("relId").value);
  const hash = await walletClient.writeContract({ account, address: CONFIG.escrowedInvoice, abi: ESCROW_ABI, functionName: "confirmDelivery", args: [id] });
  $("relResult").innerHTML = `Release submitted: <a href="${txLink(hash)}" target="_blank" rel="noopener">${hash}</a>`;
  log(`confirmDelivery(${id}) tx ${hash}`);
  await publicClient.waitForTransactionReceipt({ hash });
  log("Delivery confirmed ✓ — tUSD8 released to the payee.");
};

$("refundBtn").onclick = async () => {
  if (!needAccount()) return;
  const id = BigInt($("relId").value);
  const hash = await walletClient.writeContract({ account, address: CONFIG.escrowedInvoice, abi: ESCROW_ABI, functionName: "refundInvoice", args: [id] });
  $("relResult").innerHTML = `Refund submitted: <a href="${txLink(hash)}" target="_blank" rel="noopener">${hash}</a>`;
  log(`refundInvoice(${id}) tx ${hash}`);
  await publicClient.waitForTransactionReceipt({ hash });
  log("Refunded ✓ — escrow returned to the payer.");
};

$("lookBtn").onclick = async () => {
  const id = BigInt($("lookId").value);
  const inv = await publicClient.readContract({ address: CONFIG.escrowedInvoice, abi: ESCROW_ABI, functionName: "getInvoice", args: [id] });
  $("lookResult").textContent =
    `Invoice #${id}\n  payer:  ${inv.payer}\n  payee:  ${inv.payee}\n  amount: ${formatUnits(inv.amount, 6)} tUSD8\n  status: ${STATUS[Number(inv.status)]}\n  created: ${new Date(Number(inv.createdAt) * 1000).toISOString()}\n  expires: ${new Date(Number(inv.expiresAt) * 1000).toISOString()}\n  memo:   ${inv.memo}`;
  log(`lookup invoice ${id} → ${STATUS[Number(inv.status)]}, ${formatUnits(inv.amount, 6)} tUSD8`);
};

log("Demo loaded. Chain 44005 · tUSD8 " + CONFIG.tusd8);
if (CONFIG.payeeRegistry.startsWith("0x0000")) log("NOTE: contract addresses not set yet — fill web/config.js after deployment.");
