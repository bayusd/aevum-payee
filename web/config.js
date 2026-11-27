// Aevum Payee — deployment config.
// FILL IN AFTER DEPLOYMENT (see README "Deploy"), then redeploy this folder.
export const CONFIG = {
  chainId: 44005,
  chainName: "Aevum Testnet",
  rpcUrl: "https://rpc-test.qday.info",
  explorer: "https://explorer-test.qday.info",
  tusd8: "0x456569838f1d43009A91ebA4263147Afd7233483",
  // Deployed 27 Nov 2026 ~23:41 WIB to Aevum Testnet (chain 44005).
  // Deploy txs: PayeeRegistry 0xa7f9118fc9b915e51099369532b202e3b0f23080c38aaf89b44a0489dd9d238b
  //              EscrowedInvoice 0xd99bb7e1a1610179342886e59a3ffea5ad5c51a1a9f51c833cf395d0492dad3e
  payeeRegistry: "0x1c27074bA62cD0f5531faaDf0625e8f62587e05D",
  escrowedInvoice: "0xfB7689BF894072c18d11cc83D2b8911bBAA448df",
};
