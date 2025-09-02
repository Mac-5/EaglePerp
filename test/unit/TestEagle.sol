// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console2} from "forge-std/Test.sol";
import {Eagle} from "../../src/Eagle.sol";
import {PriceFeed} from "../../src/priceFeed/PriceFeed.sol";
import {MockPriceFeed} from "../mocks/MockPriceFeed.sol";
import {MockWBTC} from "../mocks/MockWbtc.sol";
import {DeployEagle} from "../../script/DeployEagle.s.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";

contract TestEagle is Test {
    address public bob;
    Eagle public eagle;
    PriceFeed public priceFeed;

    // Mocks
    MockWBTC public mockWBTC;
    MockPriceFeed public mockPriceFeed;

    bool public isLocal;

    function setUp() public {
        bob = makeAddr("bob");
        vm.deal(bob, 10 ether);

        // Detect if we are running on local (Anvil) or a forked network
        isLocal = block.chainid != 11155111;

        if (isLocal) {
            // Deploy mocks manually for local testing
            mockWBTC = new MockWBTC();
            mockPriceFeed = new MockPriceFeed(30_000e8);

            // Mint WBTC for bob and Eagle
            mockWBTC.mint(bob, 10e8);
            mockWBTC.mint(address(this), 1_000e8); // initial liquidity

            // Deploy Eagle using mock addresses
            eagle = new Eagle(address(mockWBTC), address(mockPriceFeed));
            priceFeed = PriceFeed(address(mockPriceFeed));
        } else {
            // Forked network: use deployed addresses
            DeployEagle deployer = new DeployEagle();
            (eagle, priceFeed) = deployer.run();
        }
    }

    /* ========== LIQUIDITY TESTS ========== */
    function testDepositLiquidity() public {
        vm.prank(bob);
        eagle.depositLiquidity{value: 1 ether}(1 ether);
        assertEq(eagle.liquidityProviders(bob), 1 ether);
    }

    function testWithdrawLiquidity() public {
        vm.startPrank(bob);
        eagle.depositLiquidity{value: 1 ether}(1 ether);
        eagle.withdrawLiquidity(1 ether);
        vm.stopPrank();
        assertEq(eagle.liquidityProviders(bob), 0);
    }

    function testRevertIfWithdrawGreaterThanDeposit() public {
        vm.startPrank(bob);
        eagle.depositLiquidity{value: 1 ether}(1 ether);
        vm.expectRevert(Eagle.InsufficientLiquidity.selector);
        eagle.withdrawLiquidity(2 ether);
        vm.stopPrank();
    }

    /* ========== PRICE TEST ========== */
    function testReadBTCUSDPrice() public view {
        int256 price = priceFeed.getLatestPrice();
        console2.log("BTC/USD price:", price);
        assertGt(price, 0);
    }

    /* ========== OPEN POSITION TEST ========== */
    function testOpenPosition() public {
        if (!isLocal) {
            console2.log("Skipping open position test on forked/live network");
            return;
        }

        vm.startPrank(bob);
        mockWBTC.approve(address(eagle), 1e8);
        eagle.openPosition(1e8, 1e8);
        vm.stopPrank();

        (uint256 size, uint256 collateral, int256 entryPrice, address owner) = eagle.traderPositions(bob);
        console2.log("Position size (in USD):", size);
        console2.log("Position collateral (in WBTC):", collateral);
        console2.log("Position entry price (in USD):", entryPrice);
        console2.log("Position owner:", owner);

        assertEq(size, 1e8);
        assertEq(collateral, 1e8);
        assertEq(owner, bob);
        assertEq(entryPrice, 30_000e8);

        assertEq(mockWBTC.balanceOf(address(eagle)), 1e8);
        assertEq(mockWBTC.balanceOf(bob), 9e8);
    }

    function test_RevertIfOpenPositionWithZeroSize() public {
        vm.startPrank(bob);
        mockWBTC.approve(address(eagle), 1e8);
        vm.expectRevert(bytes("Size must be greater than 0"));
        eagle.openPosition(0, 1e8);
        vm.stopPrank();
    }

    function test_RevertIfOpenPositionWithZeroCollateral() public {
        vm.startPrank(bob);
        mockWBTC.approve(address(eagle), 1e8);
        vm.expectRevert(bytes("Collateral must be greater than 0"));
        eagle.openPosition(1e8, 0);
        vm.stopPrank();
    }

    function test_RevertIfOpenPositionWithoutApproval() public {
        vm.startPrank(bob);
        // Not approving WBTC transfer
        vm.expectRevert();
        eagle.openPosition(1e8, 1e8);
        vm.stopPrank();
    }

    function testIncreaseSize() public {
        if (!isLocal) {
            console2.log("Skipping increase size test on forked/live network");
            return;
        }
        vm.startPrank(bob);
        mockWBTC.approve(address(eagle), 2e8);
        eagle.openPosition(1e8, 1e8);
        eagle.increasePositionSize(1e8);
        vm.stopPrank();
        (uint256 size,,,) = eagle.traderPositions(bob);
        assertEq(size, 2e8);
    }

    function test_RevertIfIncreaseSizeWithZeroAdditionalSize() public {
        vm.startPrank(bob);
        mockWBTC.approve(address(eagle), 2e8);
        eagle.openPosition(1e8, 1e8);
        vm.expectRevert(bytes("Additional size must be greater than 0"));
        eagle.increasePositionSize(0);
        vm.stopPrank();
    }

    function test_RevertIfIncreaseSizeWithoutPosition() public {
        vm.startPrank(bob);
        vm.expectRevert(bytes("No existing position"));
        eagle.increasePositionSize(1e8);
        vm.stopPrank();
    }

    function testIncreaseCollateral() public {
        if (!isLocal) {
            console2.log("Skipping increase collateral test on forked/live network");
            return;
        }
        vm.startPrank(bob);
        mockWBTC.approve(address(eagle), 2e8);
        eagle.openPosition(1e8, 1e8);
        eagle.increasePositionCollateral(1e8);
        vm.stopPrank();
        (, uint256 collateral,,) = eagle.traderPositions(bob);
        assertEq(collateral, 2e8);
    }

    function test_RevertIfIncreaseCollateralWithZeroAdditionalCollateral() public {
        vm.startPrank(bob);
        mockWBTC.approve(address(eagle), 2e8);
        eagle.openPosition(1e8, 1e8);
        vm.expectRevert(bytes("Additional collateral must be greater than 0"));
        eagle.increasePositionCollateral(0);
        vm.stopPrank();
    }

    function test_RevertIfIncreaseCollateralWithoutPosition() public {
        vm.startPrank(bob);
        vm.expectRevert(bytes("No existing position"));
        eagle.increasePositionCollateral(1e8);
        vm.stopPrank();
    }
}
