// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PayeeRegistry — Confirmation of Payee for Aevum Testnet
/// @notice Maps a recipient address to a human-readable payee name, so a payer
///         can check WHO they are paying before they sign. Built for the
///         Aevum Builder Challenge #1 (QDay), Confirmation of Payee track.
/// @dev    QDay's ERC-8004 registry is still in internal testing and not open
///         for this challenge (starter-kit docs), so the mapping lives here,
///         in our own contract. Names are stored on-chain (testnet only) and
///         also as a keccak256 hash so a payer can verify a name without
///         trusting any off-chain directory. No fees, no admin backdoors:
///         only the payee address itself can set or change its own name.
contract PayeeRegistry {
    struct Payee {
        string name;
        bytes32 nameHash;
        uint64 registeredAt;
        bool registered;
    }

    mapping(address => Payee) private _payees;

    event PayeeRegistered(address indexed payee, string name, bytes32 indexed nameHash);
    event PayeeUpdated(address indexed payee, string oldName, string newName, bytes32 indexed nameHash);

    error EmptyName();
    error NameTooLong();
    error NotRegistered(address payee);

    /// @notice Register (or re-register) the caller's own payee name.
    /// @param name Human-readable name, e.g. "Warung Kilat — Acme Supplies".
    function registerPayee(string calldata name) external {
        bytes memory b = bytes(name);
        if (b.length == 0) revert EmptyName();
        if (b.length > 64) revert NameTooLong();
        bytes32 h = keccak256(b);
        Payee storage p = _payees[msg.sender];
        if (p.registered) {
            string memory old = p.name;
            p.name = name;
            p.nameHash = h;
            emit PayeeUpdated(msg.sender, old, name, h);
        } else {
            p.name = name;
            p.nameHash = h;
            p.registeredAt = uint64(block.timestamp);
            p.registered = true;
            emit PayeeRegistered(msg.sender, name, h);
        }
    }

    /// @notice Look a payee up by address. Returns empty name + false when unknown.
    function lookup(address payee)
        external
        view
        returns (string memory name, bytes32 nameHash, uint64 registeredAt, bool registered)
    {
        Payee storage p = _payees[payee];
        return (p.name, p.nameHash, p.registeredAt, p.registered);
    }

    /// @notice True when the address has a registered name.
    function isRegistered(address payee) external view returns (bool) {
        return _payees[payee].registered;
    }

    /// @notice The core Confirmation-of-Payee check: does `payee` match the
    ///         name the payer expects? Compare against keccak256(bytes(name)).
    /// @dev    A payer (or the frontend) calls this BEFORE signing any payment.
    ///         A `false` result means STOP — the address does not match the
    ///         expected recipient name.
    function verify(address payee, bytes32 expectedNameHash) external view returns (bool) {
        Payee storage p = _payees[payee];
        if (!p.registered) return false;
        return p.nameHash == expectedNameHash;
    }

    /// @notice Convenience: hash a name exactly the way the contract does.
    function hashName(string calldata name) external pure returns (bytes32) {
        return keccak256(bytes(name));
    }
}
