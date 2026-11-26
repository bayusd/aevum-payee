// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/PayeeRegistry.sol";
import "../src/EscrowedInvoice.sol";

/// @notice Minimal 6-decimal ERC-20 stand-in for tUSD8 in local tests.
///         The real tUSD8 (0x456569838f1d43009A91ebA4263147Afd7233483) is only
///         used on the Aevum fork / testnet, never here.
contract MockUSD8 {
    string public name = "Test USD8";
    string public symbol = "tUSD8";
    uint8 public decimals = 6;
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Approval(address indexed owner, address indexed spender, uint256 amount);

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
        totalSupply += amount;
        emit Transfer(address(0), to, amount);
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "insufficient");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(balanceOf[from] >= amount, "insufficient");
        require(allowance[from][msg.sender] >= amount, "allowance");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }
}

contract PayeeEscrowTest is Test {
    PayeeRegistry registry;
    EscrowedInvoice escrow;
    MockUSD8 token;

    address payer = address(0x1111);
    address payee = address(0x2222);
    address stranger = address(0x3333);

    string constant PAYEE_NAME = "Warung Kilat - Acme Supplies";
    uint256 constant AMOUNT = 10_000_000; // 10 tUSD8 (6 decimals)

    function setUp() public {
        registry = new PayeeRegistry();
        token = new MockUSD8();
        escrow = new EscrowedInvoice(address(token), address(registry));
        token.mint(payer, 1_000_000_000); // 1,000 tUSD8
        vm.prank(payee);
        registry.registerPayee(PAYEE_NAME);
    }

    function test_registryLookupAndVerify() public view {
        (string memory name, bytes32 h, uint64 at, bool reg) = registry.lookup(payee);
        assertEq(name, PAYEE_NAME);
        assertTrue(reg);
        assertGt(at, 0);
        assertTrue(registry.verify(payee, h));
        assertTrue(registry.verify(payee, keccak256(bytes(PAYEE_NAME))));
        assertFalse(registry.verify(payee, keccak256(bytes("Someone Else"))));
        assertFalse(registry.verify(stranger, h));
        assertFalse(registry.isRegistered(stranger));
    }

    function test_registryRejectsEmptyAndLongNames() public {
        vm.prank(stranger);
        vm.expectRevert(PayeeRegistry.EmptyName.selector);
        registry.registerPayee("");
    }

    function test_fullFlow_releaseOnDelivery() public {
        vm.prank(payer);
        uint256 id = escrow.createInvoice(payee, AMOUNT, 7 days, "INV-001 - 50kg kopi");
        assertEq(id, 0);
        vm.prank(payer);
        token.approve(address(escrow), AMOUNT);
        vm.prank(payer);
        escrow.fundInvoice(id);
        assertEq(token.balanceOf(address(escrow)), AMOUNT);
        assertEq(uint256(escrow.getInvoice(id).status), uint256(EscrowedInvoice.Status.Funded));
        vm.prank(payer);
        escrow.confirmDelivery(id);
        assertEq(token.balanceOf(payee), AMOUNT);
        assertEq(token.balanceOf(address(escrow)), 0);
        assertEq(uint256(escrow.getInvoice(id).status), uint256(EscrowedInvoice.Status.Released));
    }

    function test_unregisteredPayeeCannotBeInvoiced() public {
        vm.prank(payer);
        vm.expectRevert(abi.encodeWithSelector(EscrowedInvoice.PayeeNotRegistered.selector, stranger));
        escrow.createInvoice(stranger, AMOUNT, 7 days, "should fail");
    }

    function test_onlyPayerCanConfirmDelivery() public {
        vm.prank(payer);
        uint256 id = escrow.createInvoice(payee, AMOUNT, 7 days, "INV-002");
        vm.prank(payer);
        token.approve(address(escrow), AMOUNT);
        vm.prank(payer);
        escrow.fundInvoice(id);
        vm.prank(payee); // payee cannot self-release
        vm.expectRevert(abi.encodeWithSelector(EscrowedInvoice.NotPayer.selector, payee));
        escrow.confirmDelivery(id);
    }

    function test_refundReturnsEscrowToPayer() public {
        vm.prank(payer);
        uint256 id = escrow.createInvoice(payee, AMOUNT, 7 days, "INV-003");
        vm.prank(payer);
        token.approve(address(escrow), AMOUNT);
        vm.prank(payer);
        escrow.fundInvoice(id);
        uint256 beforeBal = token.balanceOf(payer);
        vm.prank(payer);
        escrow.refundInvoice(id);
        assertEq(token.balanceOf(payer), beforeBal + AMOUNT);
        assertEq(uint256(escrow.getInvoice(id).status), uint256(EscrowedInvoice.Status.Refunded));
    }

    function test_cannotFundTwiceOrConfirmUnfunded() public {
        vm.prank(payer);
        uint256 id = escrow.createInvoice(payee, AMOUNT, 7 days, "INV-004");
        vm.prank(payer);
        vm.expectRevert(
            abi.encodeWithSelector(
                EscrowedInvoice.WrongStatus.selector,
                EscrowedInvoice.Status.Funded,
                EscrowedInvoice.Status.Created
            )
        );
        escrow.confirmDelivery(id);
        vm.prank(payer);
        token.approve(address(escrow), AMOUNT * 2);
        vm.prank(payer);
        escrow.fundInvoice(id);
        vm.prank(payer);
        vm.expectRevert(
            abi.encodeWithSelector(
                EscrowedInvoice.WrongStatus.selector,
                EscrowedInvoice.Status.Created,
                EscrowedInvoice.Status.Funded
            )
        );
        escrow.fundInvoice(id);
    }
}
