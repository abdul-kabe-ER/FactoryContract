// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ChildContract} from "./ChildContract.sol";

/**
 * @title ContractFactory
 * @author Saylani Blockchain Bootcamp
 * @notice Factory pattern: ek contract jo doosre (child) contracts deploy karta hai
 *         aur un ki registry (list) rakhta hai.
 * @dev Patrick Collins style. Koi bhi `createChild` se apna child bana sakta hai;
 *      child ka owner bananay wala hota hai, factory nahi. Factory sirf registry
 *      rakhta hai: array (saare children), mapping (ye child hamara hai ya nahi),
 *      aur har creator ke apne children ki list.
 */
contract ContractFactory {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error ContractFactory__IndexOutOfBounds(uint256 index, uint256 totalChildren);

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event ChildCreated(address indexed child, address indexed creator, uint256 indexed index, uint256 initialValue);

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    address[] private s_children;
    mapping(address child => bool isChild) private s_isChild;
    mapping(address child => address creator) private s_childCreator;
    mapping(address creator => address[] children) private s_childrenByCreator;

    /*//////////////////////////////////////////////////////////////
                             CREATE CHILD
    //////////////////////////////////////////////////////////////*/
    /**
     * @notice Naya child contract deploy karo.
     * @dev `new ChildContract(...)` on-chain naya contract banata hai. Creator
     *      (msg.sender) child ka owner banta hai. Registry teeno jagah update
     *      hoti hai aur `ChildCreated` event emit hota hai.
     * @param initialValue Child ki shuru ki value.
     * @return child Naye child contract ka address.
     */
    function createChild(uint256 initialValue) external returns (address child) {
        ChildContract newChild = new ChildContract(msg.sender, initialValue);
        child = address(newChild);

        uint256 index = s_children.length;
        s_children.push(child);
        s_isChild[child] = true;
        s_childCreator[child] = msg.sender;
        s_childrenByCreator[msg.sender].push(child);

        emit ChildCreated(child, msg.sender, index, initialValue);
    }

    /*//////////////////////////////////////////////////////////////
                            VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Ab tak kitne children banay.
    function getChildrenCount() external view returns (uint256) {
        return s_children.length;
    }

    /// @notice Saare children ke addresses.
    function getChildren() external view returns (address[] memory) {
        return s_children;
    }

    /// @notice Index par mojood child ka address. Index ghalat ho to revert.
    function getChild(uint256 index) external view returns (address) {
        if (index >= s_children.length) {
            revert ContractFactory__IndexOutOfBounds(index, s_children.length);
        }
        return s_children[index];
    }

    /// @notice Kya ye address isi factory ka banaya hua child hai?
    function isChild(address child) external view returns (bool) {
        return s_isChild[child];
    }

    /// @notice Is child ko kis ne banaya tha (child na ho to zero address).
    function getChildCreator(address child) external view returns (address) {
        return s_childCreator[child];
    }

    /// @notice Ek creator ke saare children.
    function getChildrenByCreator(address creator) external view returns (address[] memory) {
        return s_childrenByCreator[creator];
    }

    function getChildrenCountByCreator(address creator) external view returns (uint256) {
        return s_childrenByCreator[creator].length;
    }
}
