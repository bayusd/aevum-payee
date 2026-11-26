// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./PayeeRegistry.sol";

interface IERC20Minimal {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function decimals() external view returns (uint8);
}

/// @title EscrowedInvoice — payee-checked, escrowed invoice payment in tUSD8
/// @notice A payer creates an invoice for a REGISTERED payee (checked against
///         PayeeRegistry first), locks tUSD8 in escrow, and the funds are
///         released to the payee only when the payer confirms delivery.
///         If delivery never happens, the payer can refund (before release)
///         or the invoice auto-expires. Built for Aevum Builder Challenge #1
///         (QDay), Confirmation of Payee track, on Aevum Testnet (chain 44005).
/// @dev    Original code for this challenge. No admin, no fees, no upgrade
///         proxy. One invoice = one payment; amounts are in tUSD8 base units
///         (6 decimals). Shanghai EVM: no transient storage, no Cancun opcodes.
contract EscrowedInvoice {
    enum Status {
        Created, // invoice exists, not yet funded
        Funded, // tUSD8 locked in escrow
        Released, // payee paid after delivery confirmation
        Refunded // payer refunded (cancel / expiry)
    }

    struct Invoice {
        address payer;
        address payee;
        uint256 amount;
        uint64 createdAt;
        uint64 expiresAt;
        Status status;
        string memo;
    }

    IERC20Minimal public immutable token; // tUSD8 on Aevum Testnet
    PayeeRegistry public immutable registry;

    uint256 public nextInvoiceId;
    mapping(uint256 => Invoice) public invoices;

    event InvoiceCreated(
        uint256 indexed invoiceId, address indexed payer, address indexed payee, uint256 amount, uint64 expiresAt, string memo
    );
    event InvoiceFunded(uint256 indexed invoiceId, address indexed payer, uint256 amount);
    event DeliveryConfirmed(uint256 indexed invoiceId, address indexed payer, address indexed payee, uint256 amount);
    event InvoiceRefunded(uint256 indexed invoiceId, address indexed payer, uint256 amount);

    error PayeeNotRegistered(address payee);
    error ZeroAmount();
    error ZeroAddress();
    error NotPayer(address caller);
    error WrongStatus(Status expected, Status actual);
    error Expired(uint256 invoiceId);
    error NotExpired(uint256 invoiceId);
    error TransferFailed();

    // Minimal reentrancy guard (no OZ Transient dependency — Shanghai-safe).
    uint256 private _locked = 1;

    modifier nonReentrant() {
        require(_locked == 1, "reentrant");
        _locked = 2;
        _;
        _locked = 1;
    }

    constructor(address token_, address registry_) {
        if (token_ == address(0) || registry_ == address(0)) revert ZeroAddress();
        token = IERC20Minimal(token_);
        registry = PayeeRegistry(registry_);
    }

    /// @notice Create an invoice for a registered payee. The payee MUST be
    ///         registered in PayeeRegistry — this is the Confirmation-of-Payee
    ///         gate: you cannot invoice an unverified address.
    /// @param payee Registered recipient address.
    /// @param amount tUSD8 base units (6 decimals, e.g. 10 tUSD8 = 10_000_000).
    /// @param expirySeconds Seconds until the invoice expires (refundable after).
    /// @param memo Short human-readable description, e.g. "Invoice #INV-001 — 50kg kopi".
    function createInvoice(address payee, uint256 amount, uint256 expirySeconds, string calldata memo)
        external
        returns (uint256 invoiceId)
    {
        if (!registry.isRegistered(payee)) revert PayeeNotRegistered(payee);
        if (amount == 0) revert ZeroAmount();
        if (payee == address(0)) revert ZeroAddress();
        invoiceId = nextInvoiceId++;
        invoices[invoiceId] = Invoice({
            payer: msg.sender,
            payee: payee,
            amount: amount,
            createdAt: uint64(block.timestamp),
            expiresAt: uint64(block.timestamp + expirySeconds),
            status: Status.Created,
            memo: memo
        });
        emit InvoiceCreated(invoiceId, msg.sender, payee, amount, uint64(block.timestamp + expirySeconds), memo);
    }

    /// @notice Fund the invoice: pulls `amount` tUSD8 from the payer into escrow.
    /// @dev    Payer must `approve` this contract for `amount` first.
    function fundInvoice(uint256 invoiceId) external nonReentrant {
        Invoice storage inv = invoices[invoiceId];
        if (inv.status != Status.Created) revert WrongStatus(Status.Created, inv.status);
        if (msg.sender != inv.payer) revert NotPayer(msg.sender);
        if (block.timestamp > inv.expiresAt) revert Expired(invoiceId);
        inv.status = Status.Funded;
        if (!token.transferFrom(msg.sender, address(this), inv.amount)) revert TransferFailed();
        emit InvoiceFunded(invoiceId, msg.sender, inv.amount);
    }

    /// @notice Confirm delivery: releases the escrowed tUSD8 to the payee.
    ///         Only the payer can confirm — the payee cannot self-release.
    function confirmDelivery(uint256 invoiceId) external nonReentrant {
        Invoice storage inv = invoices[invoiceId];
        if (inv.status != Status.Funded) revert WrongStatus(Status.Funded, inv.status);
        if (msg.sender != inv.payer) revert NotPayer(msg.sender);
        inv.status = Status.Released;
        if (!token.transfer(inv.payee, inv.amount)) revert TransferFailed();
        emit DeliveryConfirmed(invoiceId, msg.sender, inv.payee, inv.amount);
    }

    /// @notice Refund: payer takes the escrow back. Allowed while Funded
    ///         (delivery never confirmed) or after expiry while still Created.
    function refundInvoice(uint256 invoiceId) external nonReentrant {
        Invoice storage inv = invoices[invoiceId];
        if (msg.sender != inv.payer) revert NotPayer(msg.sender);
        if (inv.status == Status.Funded) {
            inv.status = Status.Refunded;
            if (!token.transfer(inv.payer, inv.amount)) revert TransferFailed();
            emit InvoiceRefunded(invoiceId, msg.sender, inv.amount);
        } else if (inv.status == Status.Created) {
            if (block.timestamp <= inv.expiresAt) revert NotExpired(invoiceId);
            inv.status = Status.Refunded;
            emit InvoiceRefunded(invoiceId, msg.sender, 0);
        } else {
            revert WrongStatus(Status.Funded, inv.status);
        }
    }

    /// @notice Read one invoice in full.
    function getInvoice(uint256 invoiceId) external view returns (Invoice memory) {
        return invoices[invoiceId];
    }
}
