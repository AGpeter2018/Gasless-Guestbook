// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {GaslessGuestBook} from "../src/GaslessGuestBook.sol";

contract GaslessGuestBookScript is Script {

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("Deploying GaslessGuestBook...");
        console.log("Deployer address:", deployer);

        vm.startBroadcast(deployerPrivateKey);

        GaslessGuestBook guestBook = new GaslessGuestBook(deployer);

        vm.stopBroadcast();

        console.log("GaslessGuestBook deployed at:", address(guestBook));
    }
}
//   forge script script/GaslessGuestbook.s.sol \
//     --broadcast \
//     --private-key $PRIVATE_KEY \
//     --rpc-url $BOTCHAIN_RPC_URL \
//     --verify \