// SPDX-License-Identifier: MIT
pragma solidity ^0.8.10;

import {Eagle} from "../src/Eagle.sol";
import {PriceFeed} from "../src/priceFeed/PriceFeed.sol";
import {HelperConfig} from "./HelperConfig.s.sol";
import {Script} from "forge-std/Script.sol";

contract DeployEagle is Script {
    Eagle public eagle;
    PriceFeed public priceFeed;

    function run() external returns (Eagle, PriceFeed) {
        HelperConfig helperConfig = new HelperConfig();
        (address wbtc, address priceFeedAddress) = helperConfig.activeNetworkConfigAddresses();
        vm.startBroadcast();
        // Deploy Eagle using the network-specific config
        eagle = new Eagle(wbtc, priceFeedAddress);
        priceFeed = new PriceFeed(priceFeedAddress);
        vm.stopBroadcast();
        return (eagle, priceFeed);
    }
}
