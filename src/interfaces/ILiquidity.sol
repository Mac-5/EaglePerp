//SPDX-License-Identifier: MIT
pragma solidity ^0.8.10;

interface ILiquidity {
    function depositLiquidity(uint256 amount) external payable;
    function withdrawLiquidity(uint256 amount) external;
}
