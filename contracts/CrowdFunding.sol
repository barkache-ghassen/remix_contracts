// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

contract CrowFunding {
    mapping (address => uint) public Contributors; //mapping to link the address of the contributors to the donated amount
    address public manager;
    uint public minContributions;
    uint public deadLine;
    uint public targetAmount;
    uint public raisedAmount;
    uint public numOfContributors;

    struct Request{
        string description;
        address payable recipient;
        uint  value;
        bool isCompleted;
        uint noOfVoters;
        mapping (address => bool) voters;
    }

    mapping (uint => Request) public requests;
    uint public numRequests;

    modifier onlyManager() {
        require (manager == msg.sender , "Only Manager can access this function");
        _;
    }

    constructor(uint _target , uint _deadline) {
        targetAmount = _target;
        deadLine = block.timestamp +_deadline;
        minContributions = 100 wei;
        manager = msg.sender;
    }

    function sendEther() public payable {
        require(block.timestamp < deadLine , "Deadline has passed"); //to check whether the deadline has passed or not
        require(msg.value >= minContributions , "Minimum Contribution is 100 wei"); //to check whether the minimum contribution is 100 wei)

        if (Contributors[msg.sender]==0) {
            numOfContributors++;
        }
        Contributors[msg.sender]+=msg.value;
        raisedAmount += msg.value;
    }

    function getContractBalance() public view returns (uint) {
        return address(this).balance;
    }  

    function refund () public {
        require (block.timestamp > deadLine && raisedAmount < targetAmount);
        require (Contributors[msg.sender] > 0);
        address payable user = payable(msg.sender);
        user.transfer(Contributors[msg.sender]);
        Contributors[msg.sender] =0;
    }

    function createRequest (string memory _description, address payable _recipient, uint _value) public onlyManager {
        Request storage newRequest = requests[numRequests];
        numRequests++;
        newRequest.description = _description;
        newRequest.recipient = _recipient;
        newRequest.value = _value;
        newRequest.isCompleted = false;
        newRequest.noOfVoters = 0;
    }

    function voteRequest (uint _requestNo) public {
        require (Contributors[msg.sender]>0," you are not a contributor" );
        Request storage thisRequest = requests[_requestNo];
        require(thisRequest.voters[msg.sender] == false,"you already voted");
        thisRequest.noOfVoters++;
        thisRequest.voters[msg.sender] = true;
    }

    function makePayment (uint _requestNo) public onlyManager {
         require (raisedAmount > targetAmount);
         Request storage thisRequest = requests[_requestNo];
         require(thisRequest.isCompleted==false, "aldready distributed");
         require(thisRequest.noOfVoters > numOfContributors/2,"majority not reached");
         payable(thisRequest.recipient).transfer(thisRequest.value);
    }

    
}
