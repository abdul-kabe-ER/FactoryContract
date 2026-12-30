// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ContractFactory} from "../src/ContractFactory.sol";
import {ChildContract} from "../src/ChildContract.sol";

/// @notice Minimal cheatcode interface (forge-std nahi use kar rahe).
interface Vm {
    function prank(address) external;
    function startPrank(address) external;
    function stopPrank() external;
    function deal(address, uint256) external;
    function expectRevert(bytes4) external;
    function expectRevert(bytes calldata) external;
    function warp(uint256) external;
    function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32);
    function addr(uint256) external returns (address);
}

contract ContractFactoryTest {
    Vm internal vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    ContractFactory internal factory;
    address internal alice = address(0xA11CE);
    address internal bob = address(0xB0B);

    function setUp() public {
        factory = new ContractFactory();
    }

    /* ------------------------- assertion helpers ------------------------- */
    function assertEq(address a, address b, string memory m) internal pure {
        require(a == b, m);
    }

    function assertEq(uint256 a, uint256 b, string memory m) internal pure {
        require(a == b, m);
    }

    function assertTrue(bool cond, string memory m) internal pure {
        require(cond, m);
    }

    /* ------------------------------- tests ------------------------------- */

    function testCreateChildDeploysAndRegisters() public {
        vm.prank(alice);
        address childAddr = factory.createChild(42);

        require(childAddr != address(0), "child address zero nahi hona chahiye");
        assertEq(factory.getChildrenCount(), 1, "count 1 hona chahiye");
        assertEq(factory.getChild(0), childAddr, "index 0 par wahi child hona chahiye");
        assertTrue(factory.isChild(childAddr), "isChild true hona chahiye");
        assertEq(factory.getChildCreator(childAddr), alice, "creator alice honi chahiye");
    }

    function testChildOwnerIsCreatorNotFactory() public {
        vm.prank(alice);
        address childAddr = factory.createChild(7);
        ChildContract child = ChildContract(childAddr);
        // Aham nuqta: owner alice hai, factory nahi.
        assertEq(child.getOwner(), alice, "child owner creator hona chahiye");
        assertEq(child.getFactory(), address(factory), "factory address ghalat");
        assertEq(child.getValue(), 7, "initial value ghalat");
    }

    function testAnyoneCanCreateChild() public {
        vm.prank(alice);
        factory.createChild(1);
        vm.prank(bob);
        factory.createChild(2);
        vm.prank(address(0x1234));
        factory.createChild(3);
        assertEq(factory.getChildrenCount(), 3, "teen children honay chahiyein");
    }

    function testChildrenAreIndependent() public {
        vm.prank(alice);
        address first = factory.createChild(10);
        vm.prank(alice);
        address second = factory.createChild(20);
        require(first != second, "har child ka alag address hona chahiye");

        vm.prank(alice);
        ChildContract(first).setValue(99);
        assertEq(ChildContract(first).getValue(), 99, "pehle ki value badalni chahiye");
        // Dusre child par koi asar nahi.
        assertEq(ChildContract(second).getValue(), 20, "dusra child unaffected rehna chahiye");
    }

    function testOnlyChildOwnerCanSetValue() public {
        vm.prank(alice);
        address childAddr = factory.createChild(5);
        ChildContract child = ChildContract(childAddr);

        vm.prank(bob);
        vm.expectRevert(ChildContract.ChildContract__NotOwner.selector);
        child.setValue(100);

        vm.prank(alice);
        child.increment();
        assertEq(child.getValue(), 6, "increment fail");
    }

    function testRegistryByCreator() public {
        vm.startPrank(alice);
        address a1 = factory.createChild(1);
        address a2 = factory.createChild(2);
        vm.stopPrank();
        vm.prank(bob);
        address b1 = factory.createChild(3);

        address[] memory aliceChildren = factory.getChildrenByCreator(alice);
        assertEq(aliceChildren.length, 2, "alice ke 2 children honay chahiyein");
        assertEq(aliceChildren[0], a1, "alice ka pehla child ghalat");
        assertEq(aliceChildren[1], a2, "alice ka dusra child ghalat");
        assertEq(factory.getChildrenCountByCreator(bob), 1, "bob ka 1 child hona chahiye");
        assertEq(factory.getChildrenByCreator(bob)[0], b1, "bob ka child ghalat");

        address[] memory all = factory.getChildren();
        assertEq(all.length, 3, "kul 3 children honay chahiyein");
    }

    function testIsChildFalseForExternalAddress() public {
        // Factory se bahir deploy kiya gaya contract hamara child nahi hai.
        ChildContract outsider = new ChildContract(alice, 1);
        require(!factory.isChild(address(outsider)), "outsider child nahi hona chahiye");
        require(!factory.isChild(alice), "EOA child nahi hona chahiye");
        assertEq(factory.getChildCreator(address(outsider)), address(0), "creator zero hona chahiye");
    }

    function testGetChildOutOfBoundsReverts() public {
        vm.prank(alice);
        factory.createChild(1);
        vm.expectRevert(
            abi.encodeWithSelector(ContractFactory.ContractFactory__IndexOutOfBounds.selector, 5, 1)
        );
        factory.getChild(5);
    }

    function testChildTransferOwnership() public {
        vm.prank(alice);
        address childAddr = factory.createChild(5);
        ChildContract child = ChildContract(childAddr);

        vm.prank(alice);
        child.transferOwnership(bob);
        assertEq(child.getOwner(), bob, "naya owner bob hona chahiye");

        // Purana owner ab value nahi badal sakta, naya badal sakta hai.
        vm.prank(alice);
        vm.expectRevert(ChildContract.ChildContract__NotOwner.selector);
        child.setValue(1);

        vm.prank(bob);
        child.setValue(50);
        assertEq(child.getValue(), 50, "naya owner set kar sakay");
    }

    function testInitialValueZeroAllowed() public {
        vm.prank(bob);
        address childAddr = factory.createChild(0);
        assertEq(ChildContract(childAddr).getValue(), 0, "zero initial value theek hai");
        assertEq(factory.getChildrenCount(), 1, "child register hona chahiye");
    }
}
