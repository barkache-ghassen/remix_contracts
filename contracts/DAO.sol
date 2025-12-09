// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract SimpleDAO {
    struct Proposal{
        string description;
        address payable recipient;
        uint amount;
        bool executed;
        uint voteCount;
    }

    Proposal[] public proposals;
    mapping (address => bool) public members;
    mapping (uint => mapping (address => bool)) public voted;
    address public deployer;
    constructor () {
        deployer = msg.sender;
        members[msg.sender]=true;
    }
    modifier onlyDeployer(){
        require (msg.sender==deployer, "only deployer");
        _;
    }
    modifier onlyMemebers (){
        require (members[msg.sender], "Only DAO members can call this function");
        _;
    }
    receive () external payable  {}
    
    function withdrawFGunds () external onlyDeployer {
        payable(msg.sender).transfer(address(this).balance);
    }
    
    
    function addMemebers (address _member) public onlyMemebers {
        members[_member] = true;
    }

    function createProposal (string memory _description, address payable _recipient, uint _amount) public onlyMemebers {
        proposals.push(Proposal({
            description:_description,
            recipient:_recipient,
            amount:_amount,
            executed:false,
            voteCount:0
        }));
    }

    function vote (uint _proposalIndex) public onlyMemebers{
       require(!voted[_proposalIndex][msg.sender], "Already Voted");
       require(_proposalIndex < proposals.length, "Invalid proposal");

        Proposal storage proposal = proposals[_proposalIndex];
        proposal.voteCount +=1;
        voted [_proposalIndex][msg.sender] = true;

    }

    function executeProposal(uint _proposalIndex) public onlyMemebers {
        Proposal storage proposal = proposals[_proposalIndex];
        require(!proposal.executed,"proposal already executed");
        require(proposal.voteCount > (countMember()/2),"Not enough voters");
        require(address(this).balance > proposal.amount,"not enough balance");
        proposal.recipient.transfer(proposal.amount);
        proposal.executed = true;
    }

    function countMember() internal view returns (uint) {
        uint count = 0;
        for(uint i = 0; i < proposals.length; i++){
            if(members[address(uint160(i))]){
                count++;
        }} 
        return count;
    }

   
}