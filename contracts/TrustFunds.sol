// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;


contract TrustFund {

    struct Kid {
        uint amount;
        uint maturity;
        bool isClaimed;
    }
    event kidAdded (address kid , uint maturity, uint amount);
    event withdrawn (address kid , uint amount);

    mapping (address => Kid) public kids;
    address public parent;

    constructor() {
        parent = msg.sender;
    }

    function addKid (address kid, uint timeToMaturity) external payable {
        require (msg.sender == parent, "Only parent can call this function");
        require (kids[kid].amount ==0, "kid already exists");
        kids[kid]=Kid (msg.value,block.timestamp + timeToMaturity,false);
        emit kidAdded(kid, kids[kid].maturity, msg.value);
    } 

    function withdraw() external {
        Kid storage child = kids[msg.sender]; // this line retrieves and refrences the kid struct with the address that called the function 
        require (child.maturity <= block.timestamp, "too early to withdraw");
        require (child.amount > 0 , "no funds to withdraw");
        require (!child.isClaimed, "already paid");
        child.isClaimed = true;
        emit withdrawn (msg.sender, child.amount);
        payable(msg.sender).transfer(child.amount); 

    }

}