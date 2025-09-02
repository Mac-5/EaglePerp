// SPDX-License-Identifier: MIT
pragma solidity ^0.8.10;

import {MockWBTC} from "../test/mocks/MockWbtc.sol";
import {MockPriceFeed} from "../test/mocks/MockPriceFeed.sol";

contract HelperConfig {
    struct NetworkConfig {
        address wbtc;
        address priceFeed;
    }

    NetworkConfig public activeNetworkConfig;

    constructor() {
        if (block.chainid == 11155111) {
            // Sepolia
            activeNetworkConfig = getSepoliaConfig();
        } else {
            // Local Anvil
            activeNetworkConfig = getOrCreateLocalConfig();
        }
    }

    function getSepoliaConfig() internal pure returns (NetworkConfig memory) {
        return NetworkConfig({
            wbtc: 0x29f2D40B0605204364af54EC677bD022dA425d03,
            priceFeed: 0x1b44F3514812d835EB1BDB0acB33d3fA3351Ee43
        });
    }

    function getOrCreateLocalConfig() internal returns (NetworkConfig memory) {
        MockWBTC mockWbtc = new MockWBTC();
        MockPriceFeed mockPriceFeed = new MockPriceFeed(30_000 * 1e8);
        return NetworkConfig({wbtc: address(mockWbtc), priceFeed: address(mockPriceFeed)});
    }

    function activeNetworkConfigAddresses() external view returns (address, address) {
        return (activeNetworkConfig.wbtc, activeNetworkConfig.priceFeed);
    }
}
