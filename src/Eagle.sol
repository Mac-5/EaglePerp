//SPDX-License-Identifier: MIT
pragma solidity ^0.8.10;

import {ILiquidity} from "./interfaces/ILiquidity.sol";
import {PriceFeed} from "../src/priceFeed/PriceFeed.sol";
// import {ReentrancyGuard} from "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

//NOTE: DELIVERABLES
//LIQUIDITY PROVIDERS CAN DEPOSIT AND WITHDRAW LIQUIDITY
//A WAY TO GET REALTIME PRICE OF THE ASSET TRADED
//TRADERS CAN OPEN A PERPETUAL POSITION FOR BTC WITH A GIVEN SIZE AND COLLATERAL
//TRADERS CAN INCREASE THE SIZE OF THE PERPETUAL POSITION
//TRADERS CAN INCREASE THE COLLATERAL OF THE PERPETUAL POSITION
//TRADERS CANNOT UTILIZE MORE THAN A CONFIGURED PERCENTAGE OF THE DEPOSITED LIQUIDITY
//LIQUIDITY PROVIDERS CANNOT WITHDRAW LIQUIDITY THAT IS RESERVED FOR POSITIONS

//@title Eagle Perpetuals
contract Eagle is ILiquidity {
    // State variables
    struct Position {
        uint256 size; // Size of the position in BTC
        uint256 collateral; // Collateral posted for the position in BTC
        int256 entryPrice; // Entry price of the position
        address owner; // Owner of the position
    }

    PriceFeed public priceFeed;
    IERC20 public immutable wbtc;
    mapping(address => uint256) public liquidityProviders;
    mapping(address => Position) public traderPositions;
    //Events

    event LiquidityDeposited(address indexed provider, uint256 amount);
    event LiquidityWithdrawn(address indexed provider, uint256 amount);
    event PositionOpened(address indexed trader, uint256 size, uint256 collateral, uint256 entryPrice);
    //Errors

    error DepositFailed();
    error WithdrawFailed();
    error InsufficientLiquidity();
    error PositionNotFound();

    constructor(address _wbtc, address _priceFeed) {
        wbtc = IERC20(_wbtc);
        priceFeed = PriceFeed(_priceFeed);
    }

    function depositLiquidity(uint256 amount) external payable {
        // Implementation here
        liquidityProviders[msg.sender] += amount;
        emit LiquidityDeposited(msg.sender, amount);
    }

    function withdrawLiquidity(uint256 amount) external {
        // Implementation here
        if (liquidityProviders[msg.sender] < amount) {
            revert InsufficientLiquidity();
        }
        liquidityProviders[msg.sender] -= amount;
        (bool success,) = payable(msg.sender).call{value: amount}("");
        if (!success) {
            revert WithdrawFailed();
        }

        emit LiquidityWithdrawn(msg.sender, amount);
    }

    function openPosition(uint256 size, uint256 collateral) external {
        // Implementation here
        require(size > 0, "Size must be greater than 0");
        require(collateral > 0, "Collateral must be greater than 0");

        traderPositions[msg.sender] =
            Position({size: size, collateral: collateral, entryPrice: priceFeed.getLatestPrice(), owner: msg.sender});

        bool success = wbtc.transferFrom(msg.sender, address(this), collateral);
        require(success, "Collateral transfer failed");
        emit PositionOpened(msg.sender, size, collateral, uint256(traderPositions[msg.sender].entryPrice));
    }

    function increasePositionSize(uint256 additionalSize) external {
        // Implementation here
        require(additionalSize > 0, "Additional size must be greater than 0");
        Position storage position = traderPositions[msg.sender];
        require(position.owner != address(0), "No existing position");
        position.size += additionalSize;
        emit PositionOpened(msg.sender, position.size, position.collateral, uint256(position.entryPrice));
    }

    function increasePositionCollateral(uint256 additionalCollateral) external {
        // Implementation here
        require(additionalCollateral > 0, "Additional collateral must be greater than 0");
        Position storage position = traderPositions[msg.sender];
        require(position.owner != address(0), "No existing position");
        position.collateral += additionalCollateral;
        bool success = wbtc.transferFrom(msg.sender, address(this), additionalCollateral);
        require(success, "Collateral transfer failed");
        emit PositionOpened(msg.sender, position.size, position.collateral, uint256(position.entryPrice));
    }
}
