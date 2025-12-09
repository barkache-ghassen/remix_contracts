// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract Lottery {
    address public admin;
    address payable[] public participants;
    event participant(address player, uint amount);
    event winner(address player, uint amount);

    constructor() {
        admin = msg.sender;
    }

    function addParticipants() external payable {
        require (msg.value == 1 ether, "amount to enter the game is 1 ether");
        participants.push(payable(msg.sender));
        emit participant (msg.sender,msg.value);
    }

    function getBalance() public view returns (uint) {
        require (msg.sender == admin);
        return address(this).balance;
    }

    function RandomNumber() internal view returns (uint){
        return uint(keccak256(abi.encodePacked(block.timestamp, block.prevrandao, participants.length)));// performing a simple operation commonly found in the blockchain
        //pseudo random number in solidity we cannot generate a fully random number
        //abi.encodePacked part of ethereum application binary interface it takes a vraible number of arguments and pack them in a single byte array
        //block.prevando associated with the previous block in the blockchain, related to randomness in solidity; ethereum used to be a PoW so inastead of this term 
        //we would be using block.difficulty but after migration to PoS the ethereum blockchain decapricated block.difficulty 
        //keccak256 is a hash function widely used in the ethereum blockchain and outputs 256bit hash 
    }

    function pickWinner() public {
        require (msg.sender == admin, "Only admin can call this function");
        require(participants.length >= 3,"not enough participants" );
        address payable Winner;
        uint r =RandomNumber();
        uint index = r % participants.length;
        Winner = participants[index];
        Winner.transfer(address(this).balance);
        emit winner(Winner, address(this).balance);
    }
        
}