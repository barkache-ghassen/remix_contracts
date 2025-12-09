pragma solidity ^0.8.0;

contract Switch {
    
    bytes32 public data =0x9bcc16873606dc04acb98263f74c420525ddef61de0d5f18fd97d16de659131a;
    address public addres1 =0xf74C420525DdEf61DE0D5F18FD97d16dE659131a;
    bytes32 public recovered ;
    constructor() {
      recovered = keccak256(abi.encodePacked(addres1));


    }
}