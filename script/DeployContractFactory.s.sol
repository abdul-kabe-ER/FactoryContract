// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ContractFactory} from "../src/ContractFactory.sol";

/// @notice Minimal cheatcode interface (forge-std nahi use kar rahe).
interface Vm {
    function startBroadcast() external;
    function stopBroadcast() external;
}

/**
 * @title DeployContractFactory
 * @notice ContractFactory deploy karne ki script. Children baad mein
 *         `createChild(initialValue)` se bantay hain.
 * @dev Chalana: forge script script/DeployContractFactory.s.sol --rpc-url <RPC> --broadcast --private-key <KEY>
 */
contract DeployContractFactory {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    function run() external returns (ContractFactory factory) {
        vm.startBroadcast();
        factory = new ContractFactory();
        vm.stopBroadcast();
    }
}
