// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

// Uncomment this line to use console.log
// import "hardhat/console.sol";

contract Funds{
  address public owner;
  uint public totalFunds;

  constructor () payable {
    owner = msg.sender;
    totalFunds = msg.value;
  }

  function withdraw (uint _amount) public {
    require(msg.sender == owner, "Only owner can withdraw funds");
    require(_amount <= totalFunds, "Insufficient funds");

    totalFunds -= _amount;
    payable(owner).transfer(_amount);
  }
}

