// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;


contract Insurance {
    address public insurer;
    uint public policyCounter;

    struct Policy {
        address policyHolder;
        uint premium;
        uint coverageAmount;
        bool isClaimed;
        bool isClaimApproved;
        bool premiumPaid;
        bool payoutDone;
    }

    mapping (uint => Policy) public policies;

    constructor () {
        insurer = msg.sender;
    }
    receive () external payable {}
    function createPolicy (address _policyHolder, uint _premium, uint _coverageAmount) public {
        require (msg.sender == insurer, "only insurer can create a policy");
        require (_premium > 0 ,"Must be greater than 0");
        require (_coverageAmount > 0 , "coverage amount must be greate than 0");
        policyCounter++;
        policies[policyCounter] = Policy(_policyHolder, _premium, _coverageAmount, false, false, false, false);
    }


    function payPremium (uint _policyID) public payable {
        require (msg.sender == policies[_policyID].policyHolder, "Only policy holder can pay premium");
        require (msg.value == policies[_policyID].premium, "Please pay the correct premium");
        require (!policies[_policyID].premiumPaid, "Premium already paid");
        policies[_policyID].premiumPaid = true;
    }


    function submitClaim(uint _policyID) public {
        require (msg.sender == policies[_policyID].policyHolder, "Only policy holder can submit a claim");
        require (policies[_policyID].premiumPaid, "Please pay premium first");
        require (!policies[_policyID].isClaimed, "Claim already submitted");
        policies[_policyID].isClaimed = true; 
    }

    function ApproveClaim (uint _policyID) public {
        require (msg.sender == insurer, "Only insurer can approve claim");
        require (policies[_policyID].isClaimed, "Claim not submitted yet");
        require (!policies[_policyID].isClaimApproved, "Claim already approved");
        policies[_policyID].isClaimApproved = true;
    }

    function claimPayout(uint _policyID) public  {
        require (msg.sender == policies[_policyID].policyHolder, "Only policy holder can request payout");
        require (policies[_policyID].isClaimApproved, "Claim not approved");
        require (!policies[_policyID].payoutDone, "Payout already done");
        policies[_policyID].payoutDone = true;
        payable(msg.sender).transfer(policies[_policyID].coverageAmount);
    }


    function policyDetails(uint _policyID) public view returns(Policy memory) {
        return (policies[_policyID]);
    }
}