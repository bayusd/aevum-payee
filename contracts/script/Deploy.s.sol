// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/PayeeRegistry.sol";
import "../src/EscrowedInvoice.sol";

/// @notice Deploy PayeeRegistry + EscrowedInvoice to Aevum Testnet (44005).
/// @dev    tUSD8 is already deployed at 0x456569838f1d43009A91ebA4263147Afd7233483.
///         Run with a legacy tx (Aevum quirk, see starter-kit docs):
///         forge script script/Deploy.s.sol:Deploy --rpc-url https://rpc-test.qday.info \
///           --account aevum-deployer --sender <ADDR> --broadcast --legacy
///         (import the key first: cast wallet import aevum-deployer --interactive)
contract Deploy is Script {
    address constant TUSD8 = 0x456569838f1d43009A91ebA4263147Afd7233483;

    function run() external {
        vm.startBroadcast();
        PayeeRegistry registry = new PayeeRegistry();
        EscrowedInvoice escrow = new EscrowedInvoice(TUSD8, address(registry));
        vm.stopBroadcast();
        console.log("PayeeRegistry:", address(registry));
        console.log("EscrowedInvoice:", address(escrow));
        console.log("tUSD8:", TUSD8);
    }
}
