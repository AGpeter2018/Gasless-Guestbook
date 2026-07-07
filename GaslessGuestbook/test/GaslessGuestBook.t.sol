// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {GaslessGuestBook} from "../src/GaslessGuestBook.sol";

contract GaslessGuestBookTest is Test {
    GaslessGuestBook public guestBook;
    address owner = address(1);
    address user1 = address(2);
    address user2 = address(3);
    address user3 = address(4);

    event Signed(address indexed signer, string name, string message, uint256 entryId);
    event RemovedEntry(uint256 indexed removedEntryId, address indexed targetedSigner);

    function setUp() public {
        guestBook = new GaslessGuestBook(owner);
    }

    function test_InitialState() public {
        assertEq(guestBook.owner(), owner);
        assertEq(guestBook.totalEntries(), 0);
    }

    function test_SignSuccess() public {
        vm.prank(user1);
        
        vm.expectEmit(true, false, false, true);
        emit Signed(user1, "Alice", "Hello World!", 0);
        guestBook.sign("Alice", "Hello World!");

        assertEq(guestBook.totalEntries(), 1);
        assertTrue(guestBook.hasSigned(user1));
        assertEq(guestBook.signerIndex(user1), 0);

        GaslessGuestBook.GuestbookEntry[] memory entries = guestBook.getEntries(0, 10);
        assertEq(entries.length, 1);
        assertEq(entries[0].name, "Alice");
        assertEq(entries[0].message, "Hello World!");
        assertEq(entries[0].signer, user1);
    }

    function test_RevertIfAlreadySigned() public {
        vm.startPrank(user1);
        guestBook.sign("Alice", "Hello World!");
        vm.expectRevert(GaslessGuestBook.AlreadySigned.selector);
        guestBook.sign("Alice Again", "Second Message");
        vm.stopPrank();
    }

    function test_RevertEmptyNameOrMessage() public {
        vm.startPrank(user1);
        vm.expectRevert(GaslessGuestBook.EmptyName.selector);
        guestBook.sign("", "Hello World!");

        vm.expectRevert(GaslessGuestBook.EmptyMessage.selector);
        guestBook.sign("Alice", "");
        vm.stopPrank();
    }

    function test_RevertTooLongNameOrMessage() public {
        string memory longName = new string(51);
        string memory longMessage = new string(101);

        vm.startPrank(user1);
        vm.expectRevert(GaslessGuestBook.NameTooLong.selector);
        guestBook.sign(longName, "Hello World!");

        vm.expectRevert(GaslessGuestBook.MessageTooLong.selector);
        guestBook.sign("Alice", longMessage);
        vm.stopPrank();
    }

    function test_GetEntriesPagination() public {
        vm.prank(user1); guestBook.sign("Alice", "Msg 1");
        vm.prank(user2); guestBook.sign("Bob", "Msg 2");
        vm.prank(user3); guestBook.sign("Charlie", "Msg 3");

        // getEntries returns newest first
        GaslessGuestBook.GuestbookEntry[] memory entries = guestBook.getEntries(0, 2);
        assertEq(entries.length, 2);
        assertEq(entries[0].name, "Charlie"); // newest
        assertEq(entries[1].name, "Bob");     // second newest

        GaslessGuestBook.GuestbookEntry[] memory entries2 = guestBook.getEntries(2, 2);
        assertEq(entries2.length, 1);
        assertEq(entries2[0].name, "Alice"); // oldest
    }

    function test_RemoveEntry() public {
        vm.prank(user1); guestBook.sign("Alice", "Msg 1");
        vm.prank(user2); guestBook.sign("Bob", "Msg 2");
        vm.prank(user3); guestBook.sign("Charlie", "Msg 3");

        vm.prank(owner);
        vm.expectEmit(true, true, false, true);
        emit RemovedEntry(1, user2);
        guestBook.removeEntry(1); // Remove Bob

        assertEq(guestBook.totalEntries(), 2);
        assertFalse(guestBook.hasSigned(user2));
        assertEq(guestBook.signerIndex(user2), 0); // deleted

        // Charlie (index 2) should be moved to index 1
        assertEq(guestBook.signerIndex(user3), 1);
        
        // Let's verify entries via getEntries (newest first, so index 1 then index 0)
        // Array is now [Alice, Charlie]
        GaslessGuestBook.GuestbookEntry[] memory entries = guestBook.getEntries(0, 10);
        assertEq(entries.length, 2);
        assertEq(entries[0].name, "Charlie");
        assertEq(entries[1].name, "Alice");
    }

    function test_RemoveEntryReverts() public {
        vm.prank(user1); guestBook.sign("Alice", "Msg 1");

        // Unauthorized
        vm.prank(user2);
        vm.expectRevert(GaslessGuestBook.Unauthorized.selector);
        guestBook.removeEntry(0);

        // EntryNotFound
        vm.prank(owner);
        vm.expectRevert(GaslessGuestBook.EntryNotFound.selector);
        guestBook.removeEntry(1);
    }
}
