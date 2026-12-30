// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title ChildContract
 * @notice Factory ke zariye bannay wala chhota contract (SimpleStorage style).
 * @dev Har child ka apna owner (jis ne factory se banwaya) aur apni value hoti hai.
 *      Sirf owner value badal sakta hai.
 */
contract ChildContract {
    error ChildContract__NotOwner();
    error ChildContract__ZeroAddress();

    event ValueChanged(address indexed changedBy, uint256 oldValue, uint256 newValue);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    address private s_owner;
    uint256 private s_value;
    address private immutable i_factory;

    /**
     * @param owner_ Child ka owner (factory caller ko pass karta hai, factory khud nahi).
     * @param initialValue Shuru ki value.
     */
    constructor(address owner_, uint256 initialValue) {
        if (owner_ == address(0)) revert ChildContract__ZeroAddress();
        s_owner = owner_;
        s_value = initialValue;
        i_factory = msg.sender;
    }

    modifier onlyOwner() {
        if (msg.sender != s_owner) revert ChildContract__NotOwner();
        _;
    }

    /// @notice Value set karo (sirf owner).
    function setValue(uint256 newValue) external onlyOwner {
        uint256 oldValue = s_value;
        s_value = newValue;
        emit ValueChanged(msg.sender, oldValue, newValue);
    }

    /// @notice Value mein 1 ka izafa karo (sirf owner).
    function increment() external onlyOwner {
        uint256 oldValue = s_value;
        s_value = oldValue + 1;
        emit ValueChanged(msg.sender, oldValue, s_value);
    }

    /// @notice Ownership kisi aur ko do (sirf owner, zero address nahi).
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ChildContract__ZeroAddress();
        address previousOwner = s_owner;
        s_owner = newOwner;
        emit OwnershipTransferred(previousOwner, newOwner);
    }

    function getValue() external view returns (uint256) {
        return s_value;
    }

    function getOwner() external view returns (address) {
        return s_owner;
    }

    /// @notice Kis factory ne ye child banaya tha.
    function getFactory() external view returns (address) {
        return i_factory;
    }
}
