// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {TrustMeBro} from "../src/TrustMeBro.sol";

contract DeployTrustMeBro is Script {
    function run() external returns (TrustMeBro) {
        vm.startBroadcast();

        // Deploy with 1 million initial supply and 10 million cap
        TrustMeBro token = new TrustMeBro(1_000_000, 10_000_000);

        vm.stopBroadcast();
        return token;
    }
}
