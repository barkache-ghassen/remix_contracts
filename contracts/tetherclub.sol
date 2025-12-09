/**
 *Submitted for verification at BscScan.com on 2025-10-02
*/

/**
 *Submitted for verification at testnet.bscscan.com on 2025-10-02
*/

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

abstract contract ReentrancyGuard {
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;
    uint256 private _status;

    constructor() {
        _status = _NOT_ENTERED;
    }

    modifier nonReentrant() {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

contract TetherClub is ReentrancyGuard {
    IERC20 public immutable token;
    address public creator;
    address public immutable marketingWallet;
    
    // Constants
    uint256 public constant SILVER_POOL_LIMIT = 100000;
    uint256 public constant GOLD_POOL_LIMIT = 75000;
    uint256 public constant PLATINUM_POOL_LIMIT = 25000;


    uint256 public  FlushedIncome;
    uint256 public constant SILVER_QUALIFICATION_TIME = 30 days;
    uint256 public constant GOLD_QUALIFICATION_TIME = 75 days;
    uint256 public constant PLATINUM_QUALIFICATION_TIME = 135 days;
    
    uint256 public constant SILVER_LEVEL1_REQ = 1000e18;
    uint256 public constant SILVER_LEVEL2_REQ = 10000e18;
    uint256 public constant GOLD_LEVEL3_REQ = 50000e18;
    uint256 public constant GOLD_LEVEL4_REQ = 125000e18;
    uint256 public constant PLATINUM_LEVEL5_REQ = 625000e18;
    
    // ROI Constants
    uint256 public constant BASE_PERCENT = 4; // 0.4% daily
    uint256 public constant PERCENTS_DIVIDER = 1000;
    uint256 public constant TIME_STEP = 1 days;
    uint256[50] public levelPercentages = [
        2500, 1500, 700, 500, 300,  // 1-5
        150, 150, 150, 150, 150,    // 6-10
        125, 125, 125, 125, 125, 125, 125, 125, 125, 125, // 11-20
        100, 100, 100, 100, 100, 100, 100, 100, 100, 100, // 21-30
        75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75 // 31-50
    ];
    
    struct Deposit {
        uint256 amount;
        uint256 start;
    }

    struct UserWallet {
    uint256 balance;
    uint256 lastWithdrawalTime;
    uint256 withdrawnInLast24Hours;
    }
    
    struct UserBasic {
        address referrer;
        uint256 totalInvestment; 
        uint256 firstInvestmentTime;
        uint256 lastROICalculation;
        uint256 totalWithdrawn;
        uint256 sponsorIncome;
        uint256 generationIncome;
        uint256 totalROIWithdrawn;
        uint256 totalPoolIncomeWithdrawn;
        uint256 totalSponsorWithdrawn;
        uint256 totalGenerationWithdrawn;
        Deposit[] deposits;
    }
    
    struct UserNetwork {
        uint256[50] levelBusiness;
        uint256[50] structure;        
        uint256 totalTeam;
        uint256 activeDirects;
        bool silverPoolMember;
        bool goldPoolMember;
        bool platinumPoolMember;
        uint256 silverPoolJoinTime;
        uint256 goldPoolJoinTime;
        uint256 platinumPoolJoinTime;
    }
    
    struct Pool {
        uint256 totalAmount;
        uint256 memberCount;
        uint256 lastDistribution;
        uint256 distributionRound;
        mapping(uint256 => address) members;
        mapping(address => bool) isMember;
        mapping(address => uint256) memberJoinRound;
    }
    
    // Mappings
    mapping(address => UserBasic) public userBasic;
    mapping(address => UserNetwork) public userNetwork;
    mapping(address => uint256) public dailyROI;
    mapping(address => mapping(string => uint256)) public userLastClaimedRound;
    mapping(address => UserWallet) public userWallet;
    
    // Pool instances
    Pool public silverPool;
    Pool public goldPool;
    Pool public platinumPool;
    
    // Pool distribution tracking
    mapping(string => uint256) public poolRoundRewards;
    
    uint256 public totalUsers;
    

    event UserJoined(address indexed user, address indexed referrer, uint256 amount, uint256 netInvestment);
    event InvestmentMade(address indexed user, uint256 amount, uint256 netInvestment);
    event ROICalculated(address indexed user, uint256 amount);
    event WithdrawalMade(address indexed user, uint256 amount);
    event PoolJoined(address indexed user, string poolType);
    event PoolDistributionRecorded(string poolType, uint256 totalAmount, uint256 perMember);
    event PoolRewardsClaimed(address indexed user, uint256 amount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    
    constructor(address _token, address _marketingWallet) {
        token = IERC20(_token);
        creator = msg.sender;
        marketingWallet = _marketingWallet;
        
        silverPool.lastDistribution = block.timestamp;
        goldPool.lastDistribution = block.timestamp;
        platinumPool.lastDistribution = block.timestamp;
    }
    
    modifier onlyInvestor() {
        require(userBasic[msg.sender].firstInvestmentTime > 0, "Not an investor");
        _;
    }
    

    function invest(address _referrer, uint256 _amount) external nonReentrant {
        require(_amount >= 10e18, "Minimum $10 Second and onwards");
        require(_amount % 10e18 == 0, "Must be multiple of 10");
        require(userBasic[msg.sender].deposits.length < 100, "Max Deposit is 100 times only");
        require(token.transferFrom(msg.sender, address(this), _amount), "Transfer failed");
        uint256 registrationFee = (_amount * 10) / 100;
        uint256 actualInvestment = _amount - registrationFee;
        bool isFirstTime = userBasic[msg.sender].firstInvestmentTime == 0;
        if (isFirstTime) {
             require(_amount >= 120e18, "Minimum $120 first time");
            address validReferrer = (_referrer == address(0) || userBasic[_referrer].firstInvestmentTime == 0) ? creator : _referrer;
            userBasic[msg.sender].referrer = validReferrer;
            userBasic[msg.sender].firstInvestmentTime = block.timestamp;
            userBasic[msg.sender].lastROICalculation = block.timestamp;
            if (validReferrer != address(0)) {
                userNetwork[validReferrer].activeDirects++;
            }
            totalUsers++;
            emit UserJoined(msg.sender, validReferrer, _amount, actualInvestment);
        } else {
            emit InvestmentMade(msg.sender, _amount, actualInvestment);
        }
        userBasic[msg.sender].totalInvestment += actualInvestment;
        userBasic[msg.sender].deposits.push(Deposit(actualInvestment, block.timestamp));
        uint256 creatorFee = (actualInvestment * 75) / 1000; 
        uint256 marketingFee = (actualInvestment * 5) / 100;
        uint256 silverFee = (actualInvestment * 25) / 1000; 
        uint256 goldFee = (actualInvestment * 15) / 1000;
        uint256 platinumFee = (actualInvestment * 10) / 1000;
        
        require(token.transfer(creator, creatorFee), "Creator transfer failed");
        require(token.transfer(marketingWallet, marketingFee), "Marketing transfer failed");
        
        silverPool.totalAmount += silverFee;
        goldPool.totalAmount += goldFee;
        platinumPool.totalAmount += platinumFee;

        _updateLevelBusiness(msg.sender, actualInvestment, isFirstTime);
        _distributeRegistrationIncome(userBasic[msg.sender].referrer, registrationFee);
        _checkUplinerPoolQualifications(msg.sender);
        _checkAndDistributePools();
    }
    
    function withdraw() external onlyInvestor nonReentrant {
        _updateROI(msg.sender);
        uint256 totalIncome = dailyROI[msg.sender] + userBasic[msg.sender].sponsorIncome + 
                             userBasic[msg.sender].generationIncome;
        require(totalIncome > 10e18, "Min 10 USDT");
        uint256 incomeCapLimit = (userBasic[msg.sender].totalInvestment * 325) / 100;
        uint256 nonROIIncome = userBasic[msg.sender].sponsorIncome + userBasic[msg.sender].generationIncome;
        
        uint256 WithdrawnsubtractROi = userBasic[msg.sender].totalWithdrawn - userBasic[msg.sender].totalROIWithdrawn;
        if (WithdrawnsubtractROi + nonROIIncome > incomeCapLimit) {
            if (WithdrawnsubtractROi < incomeCapLimit) {
                uint256 allowedNonROI = incomeCapLimit - WithdrawnsubtractROi;
                uint256 totalNonROI = userBasic[msg.sender].sponsorIncome + userBasic[msg.sender].generationIncome;
                if (totalNonROI > 0) {
                    userBasic[msg.sender].sponsorIncome = (userBasic[msg.sender].sponsorIncome * allowedNonROI) / totalNonROI;
                    userBasic[msg.sender].generationIncome = (userBasic[msg.sender].generationIncome * allowedNonROI) / totalNonROI;
                }
            } else {
                userBasic[msg.sender].sponsorIncome = 0;
                userBasic[msg.sender].generationIncome = 0;
            }
            
            totalIncome = dailyROI[msg.sender] + userBasic[msg.sender].sponsorIncome + userBasic[msg.sender].generationIncome;
        }
        
        uint256 generationAmount = (dailyROI[msg.sender] * 75) / 100;
        if (generationAmount > 0) {

            if(userBasic[msg.sender].totalROIWithdrawn  >= userBasic[msg.sender].totalInvestment)
            {
                generationAmount = 0;
            }else if (userBasic[msg.sender].totalROIWithdrawn +  dailyROI[msg.sender] > userBasic[msg.sender].totalInvestment )
            {
               uint256 RoiUptoInvestment =   userBasic[msg.sender].totalInvestment  - userBasic[msg.sender].totalROIWithdrawn;
                generationAmount = (RoiUptoInvestment * 75) / 100;
            }
            if(generationAmount  > 0 )
            {   
                  _distributeGenerationIncome(userBasic[msg.sender].referrer, generationAmount);
            }
          
        }
        userWallet[msg.sender].balance += totalIncome;
        
        userBasic[msg.sender].totalWithdrawn += totalIncome;
        userBasic[msg.sender].totalROIWithdrawn += dailyROI[msg.sender];
        userBasic[msg.sender].totalSponsorWithdrawn += userBasic[msg.sender].sponsorIncome;
        userBasic[msg.sender].totalGenerationWithdrawn += userBasic[msg.sender].generationIncome;
        userBasic[msg.sender].lastROICalculation = block.timestamp;
        
        dailyROI[msg.sender] = 0;
        userBasic[msg.sender].sponsorIncome = 0;
        userBasic[msg.sender].generationIncome = 0;
        
        emit WithdrawalMade(msg.sender, totalIncome);
    }
    
    function claimPoolRewards() external onlyInvestor  nonReentrant{
        uint256 totalRewards = 0;
        if (userNetwork[msg.sender].silverPoolMember) {
            uint256 silverRewards = _calculatePoolRewards(msg.sender, "Silver");
            totalRewards += silverRewards;
            if (silverRewards > 0) {
                userLastClaimedRound[msg.sender]["Silver"] = silverPool.distributionRound;
            }
        }
        
        if (userNetwork[msg.sender].goldPoolMember) {
            uint256 goldRewards = _calculatePoolRewards(msg.sender, "Gold");
            totalRewards += goldRewards;
            if (goldRewards > 0) {
                userLastClaimedRound[msg.sender]["Gold"] = goldPool.distributionRound;
            }
        }
        
        if (userNetwork[msg.sender].platinumPoolMember) {
            uint256 platinumRewards = _calculatePoolRewards(msg.sender, "Platinum");
            totalRewards += platinumRewards;
            if (platinumRewards > 0) {
                userLastClaimedRound[msg.sender]["Platinum"] = platinumPool.distributionRound;
            }
        }
        
        require(totalRewards > 0, "No pool rewards to claim");
        
        uint256 incomeCapLimit = (userBasic[msg.sender].totalInvestment * 325) / 100;

        uint256 currentNonROIIncome = userBasic[msg.sender].totalWithdrawn -  userBasic[msg.sender].totalROIWithdrawn;
        
        if (currentNonROIIncome + totalRewards > incomeCapLimit) {
            if (currentNonROIIncome < incomeCapLimit) {
                totalRewards = incomeCapLimit - currentNonROIIncome;
            } else {
                totalRewards = 0;
            }
        }
        
        require(totalRewards > 0, "Pool income cap exceeded");
        
        userBasic[msg.sender].totalWithdrawn += totalRewards;
        userBasic[msg.sender].totalPoolIncomeWithdrawn += totalRewards;
        userWallet[msg.sender].balance += totalRewards;
        emit PoolRewardsClaimed(msg.sender, totalRewards);
    }

    function WalletWithdraw(uint256 _amount) external onlyInvestor nonReentrant {
    require(_amount >= 10e18, "Minimum withdrawal is $10");
    require(_amount <= 1000e18, "Maximum withdrawal is $1000");
    require(userWallet[msg.sender].balance >= _amount, "Insufficient wallet balance");
    
    uint256 MAX_DAILY_WITHDRAWAL = 1000e18;
    uint256 TIME_WINDOW = 1 days;
    if (block.timestamp >= userWallet[msg.sender].lastWithdrawalTime + TIME_WINDOW) {
        userWallet[msg.sender].withdrawnInLast24Hours = 0;
        userWallet[msg.sender].lastWithdrawalTime = block.timestamp;
    }
    uint256 remainingLimit = MAX_DAILY_WITHDRAWAL - userWallet[msg.sender].withdrawnInLast24Hours;
    require(remainingLimit > 0, "Daily limit reached. Try again after 24 hours");
    require(_amount <= remainingLimit, "Amount exceeds daily limit");
    userWallet[msg.sender].balance -= _amount;
    userWallet[msg.sender].withdrawnInLast24Hours += _amount;
    if (userWallet[msg.sender].lastWithdrawalTime == 0) {
        userWallet[msg.sender].lastWithdrawalTime = block.timestamp;
    }
    require(token.transfer(msg.sender, _amount), "Transfer failed");   
}   
    function _distributeRegistrationIncome(address _upline, uint256 _fee) internal {
        uint256 distributionAmount = (_fee * 75) / 100;
        address currentUpline = _upline;
        for (uint256 levelIndex = 0 ;  levelIndex < 50;  levelIndex++ ) {
            uint256 levelIncome = (distributionAmount * levelPercentages[levelIndex]) / 10000;
            if(currentUpline != address(0))
            {
                uint256 requiredDirects = ((levelIndex / 5) + 1) > 10 ? 10 : ((levelIndex / 5) + 1);
                if (userNetwork[currentUpline].activeDirects >= requiredDirects ) { 
                        uint256 incomeCapLimit = (userBasic[currentUpline].totalInvestment * 325) / 100;
                        uint256 WithdrawnsubtractROi = userBasic[currentUpline].totalWithdrawn - userBasic[currentUpline].totalROIWithdrawn;
                        uint256 currentNonROIIncome = WithdrawnsubtractROi + 
                                                    userBasic[currentUpline].sponsorIncome + 
                                                    userBasic[currentUpline].generationIncome;
                        
                        if (currentNonROIIncome + levelIncome <= incomeCapLimit) {
                            userBasic[currentUpline].sponsorIncome += levelIncome;
                        } else if (currentNonROIIncome < incomeCapLimit) {
                            userBasic[currentUpline].sponsorIncome += (incomeCapLimit - currentNonROIIncome);
                        }
                         
                }else {
                    FlushedIncome += levelIncome;
                }
            }else {
                FlushedIncome += levelIncome;
            }
            currentUpline = userBasic[currentUpline].referrer;
        }
    }
    
    function _distributeGenerationIncome(address _upline, uint256 _amount) internal {
        address currentUpline = _upline;
        
        
        for (uint256 levelIndex = 0 ;   levelIndex < 50; levelIndex++) {
            uint256 levelIncome = (_amount * levelPercentages[levelIndex]) / 10000;
            if(currentUpline != address(0))
            {            
                if (userBasic[currentUpline].firstInvestmentTime > 0) {
                    uint256 requiredDirects = ((levelIndex / 5) + 1) > 10 ? 10 : ((levelIndex / 5) + 1);
                    if (userNetwork[currentUpline].activeDirects >= requiredDirects ) {
                            uint256 WithdrawnsubtractROi = userBasic[currentUpline].totalWithdrawn - userBasic[currentUpline].totalROIWithdrawn;
                            uint256 incomeCapLimit = (userBasic[currentUpline].totalInvestment * 325) / 100;
                            uint256 currentNonROIIncome =WithdrawnsubtractROi + 
                                                        userBasic[currentUpline].sponsorIncome + 
                                                        userBasic[currentUpline].generationIncome;
                            
                            if (currentNonROIIncome + levelIncome <= incomeCapLimit) {
                                userBasic[currentUpline].generationIncome += levelIncome;
                            } else if (currentNonROIIncome < incomeCapLimit) {
                                userBasic[currentUpline].generationIncome += (incomeCapLimit - currentNonROIIncome);
                            }
                            
                    }
                    else{
                        FlushedIncome += levelIncome;
                    }
                }
            }
            else 
            {
                FlushedIncome += levelIncome;
            }
            currentUpline = userBasic[currentUpline].referrer;
        }
    }
    
    function _updateLevelBusiness(address _user, uint256 _amount, bool _isFirstTime) internal {
        address upline = userBasic[_user].referrer;
        for (uint8 i = 0; i < 50 && upline != address(0); i++) {
            userNetwork[upline].levelBusiness[i] += _amount;
            
            if (_isFirstTime) {
                userNetwork[upline].structure[i]++;
                userNetwork[upline].totalTeam++;
            }
            
            upline = userBasic[upline].referrer;
        }
    }
    
    function _updateROI(address _user) internal {
        UserBasic storage user = userBasic[_user];
        if (user.firstInvestmentTime == 0) return;
        uint256 totalPendingROI = 0;
        uint256 totalROIWithdrawn = user.totalROIWithdrawn;
        uint256 maxROI = (user.totalInvestment * 175) / 100;
        if (totalROIWithdrawn >= maxROI) return;
        for (uint256 i = 0; i < user.deposits.length; i++) {
            uint256 startTime = user.deposits[i].start > user.lastROICalculation ? 
                               user.deposits[i].start : user.lastROICalculation;
            if (block.timestamp > startTime) {
                uint256 timeDiff = block.timestamp - startTime;
                uint256 dailyReturn = (user.deposits[i].amount * BASE_PERCENT) / PERCENTS_DIVIDER;
                uint256 pendingForDeposit = (dailyReturn * timeDiff) / TIME_STEP;
                
                totalPendingROI += pendingForDeposit;
            }
        }
        
        if (totalROIWithdrawn + totalPendingROI > maxROI) {
            totalPendingROI = maxROI - totalROIWithdrawn;
        }
        
        if (totalPendingROI > 0) {
            dailyROI[_user] += totalPendingROI;
            emit ROICalculated(_user, totalPendingROI);
        }
    }
    
    function _checkUplinerPoolQualifications(address _newInvestor) internal {
        address upline = userBasic[_newInvestor].referrer;
        for (uint8 level = 0; level < 5 && upline != address(0); level++) {
            _checkPoolQualificationForUser(upline);
            upline = userBasic[upline].referrer;
        }
    }
    
    function _checkPoolQualificationForUser(address _user) internal {
        if (!userNetwork[_user].silverPoolMember && silverPool.memberCount < SILVER_POOL_LIMIT) {
            if (block.timestamp <= userBasic[_user].firstInvestmentTime + SILVER_QUALIFICATION_TIME) {
                if (userNetwork[_user].levelBusiness[0] >= SILVER_LEVEL1_REQ && 
                    userNetwork[_user].levelBusiness[1] >= SILVER_LEVEL2_REQ && userNetwork[_user].activeDirects >= 10) {
                    _joinPool(_user, "Silver");
                }   
            }
        }
        if (!userNetwork[_user].goldPoolMember && 
            goldPool.memberCount < GOLD_POOL_LIMIT) {
            if (block.timestamp <= userBasic[_user].firstInvestmentTime + GOLD_QUALIFICATION_TIME) {
                if (
                    
                    userNetwork[_user].levelBusiness[0] >= SILVER_LEVEL1_REQ && 
                    userNetwork[_user].levelBusiness[1] >= SILVER_LEVEL2_REQ &&
                    userNetwork[_user].levelBusiness[2] >= GOLD_LEVEL3_REQ && 
                    userNetwork[_user].levelBusiness[3] >= GOLD_LEVEL4_REQ &&  userNetwork[_user].activeDirects >= 10) {
                    _joinPool(_user, "Gold");
                }
            }
        }
        if (!userNetwork[_user].platinumPoolMember && 
            platinumPool.memberCount < PLATINUM_POOL_LIMIT) {
            if (block.timestamp <= userBasic[_user].firstInvestmentTime + PLATINUM_QUALIFICATION_TIME) {
                if ( userNetwork[_user].levelBusiness[0] >= SILVER_LEVEL1_REQ && 
                    userNetwork[_user].levelBusiness[1] >= SILVER_LEVEL2_REQ &&
                    userNetwork[_user].levelBusiness[2] >= GOLD_LEVEL3_REQ && 
                    userNetwork[_user].levelBusiness[3] >= GOLD_LEVEL4_REQ && userNetwork[_user].levelBusiness[4] >= PLATINUM_LEVEL5_REQ &&  userNetwork[_user].activeDirects >= 10) { // Level 5 = index 4
                    _joinPool(_user, "Platinum");
                }
            }
        }
    }
    
    function _joinPool(address _user, string memory _poolType) internal {
        if (keccak256(bytes(_poolType)) == keccak256(bytes("Silver"))) {
            userNetwork[_user].silverPoolMember = true;
            userNetwork[_user].silverPoolJoinTime = block.timestamp;
            silverPool.members[silverPool.memberCount] = _user;
            silverPool.isMember[_user] = true;
            silverPool.memberJoinRound[_user] = silverPool.distributionRound;
            silverPool.memberCount++;
        } else if (keccak256(bytes(_poolType)) == keccak256(bytes("Gold"))) {
            userNetwork[_user].goldPoolMember = true;
            userNetwork[_user].goldPoolJoinTime = block.timestamp;
            goldPool.members[goldPool.memberCount] = _user;
            goldPool.isMember[_user] = true;
            goldPool.memberJoinRound[_user] = goldPool.distributionRound;
            goldPool.memberCount++;
        } else if (keccak256(bytes(_poolType)) == keccak256(bytes("Platinum"))) {
            userNetwork[_user].platinumPoolMember = true;
            userNetwork[_user].platinumPoolJoinTime = block.timestamp;
            platinumPool.members[platinumPool.memberCount] = _user;
            platinumPool.isMember[_user] = true;
            platinumPool.memberJoinRound[_user] = platinumPool.distributionRound;
            platinumPool.memberCount++;
        }
        emit PoolJoined(_user, _poolType);
    }
    
    function _checkAndDistributePools() internal {
        if (block.timestamp >= silverPool.lastDistribution + 1 days) {
            _recordPoolDistribution("Silver");
        }
        if (block.timestamp >= goldPool.lastDistribution + 1 days) {
            _recordPoolDistribution("Gold");
        }
        if (block.timestamp >= platinumPool.lastDistribution + 1 days) {
            _recordPoolDistribution("Platinum");
        }
    }
    
    function _recordPoolDistribution(string memory _poolType) internal {
        if (keccak256(bytes(_poolType)) == keccak256(bytes("Silver"))) {
            if (silverPool.memberCount > 0 && silverPool.totalAmount > 0) {
                uint256 perMember = silverPool.totalAmount / silverPool.memberCount;
                string memory roundKey = string(abi.encodePacked("Silver", silverPool.distributionRound));
                poolRoundRewards[roundKey] = perMember;
                emit PoolDistributionRecorded("Silver", silverPool.totalAmount, perMember);
                silverPool.totalAmount = 0;
            }else {
                FlushedIncome +=silverPool.totalAmount;
                 silverPool.totalAmount = 0;
            }
            silverPool.lastDistribution = block.timestamp;
            silverPool.distributionRound++;
        } else if (keccak256(bytes(_poolType)) == keccak256(bytes("Gold"))) {
            if (goldPool.memberCount > 0 && goldPool.totalAmount > 0) {
                uint256 perMember = goldPool.totalAmount / goldPool.memberCount;
                string memory roundKey = string(abi.encodePacked("Gold", goldPool.distributionRound));
                poolRoundRewards[roundKey] = perMember;
                emit PoolDistributionRecorded("Gold", goldPool.totalAmount, perMember);
                goldPool.totalAmount = 0;
            }else {
                FlushedIncome +=goldPool.totalAmount;
                 goldPool.totalAmount = 0;
            }
            goldPool.lastDistribution = block.timestamp;
            goldPool.distributionRound++;
        } else if (keccak256(bytes(_poolType)) == keccak256(bytes("Platinum"))) {
            if (platinumPool.memberCount > 0 && platinumPool.totalAmount > 0) {
                uint256 perMember = platinumPool.totalAmount / platinumPool.memberCount;
                string memory roundKey = string(abi.encodePacked("Platinum", platinumPool.distributionRound));
                poolRoundRewards[roundKey] = perMember;
                emit PoolDistributionRecorded("Platinum", platinumPool.totalAmount, perMember);
                platinumPool.totalAmount = 0;
            }else 
            {
                FlushedIncome +=platinumPool.totalAmount;
                 platinumPool.totalAmount = 0;
            }
            platinumPool.lastDistribution = block.timestamp;
            platinumPool.distributionRound++;
        }
    }
    
    function _calculatePoolRewards(address _user, string memory _poolType) internal view returns (uint256) {
        Pool storage pool;
        uint256 userJoinRound;
        
        if (keccak256(bytes(_poolType)) == keccak256(bytes("Silver"))) {
            pool = silverPool;
            userJoinRound = silverPool.memberJoinRound[_user];
        } else if (keccak256(bytes(_poolType)) == keccak256(bytes("Gold"))) {
            pool = goldPool;
            userJoinRound = goldPool.memberJoinRound[_user];
        } else if (keccak256(bytes(_poolType)) == keccak256(bytes("Platinum"))) {
            pool = platinumPool;
            userJoinRound = platinumPool.memberJoinRound[_user];
        } else {
            return 0;
        }
        uint256 totalRewards = 0;
        uint256 lastClaimedRound = userLastClaimedRound[_user][_poolType];
        uint256 startRound = lastClaimedRound > userJoinRound ? lastClaimedRound : userJoinRound;
        
        for (uint256 round = startRound; round < pool.distributionRound; round++) {
            string memory roundKey = string(abi.encodePacked(_poolType, round));
            uint256 roundReward = poolRoundRewards[roundKey];
            if (roundReward > 0) {
                totalRewards += roundReward;
            }
        }
        return totalRewards;
    }
    
    // VIEW FUNCTIONS
    function getUserBasicInfo(address _user) external view returns (
        address referrer,
        uint256 totalInvestment,
        uint256 firstInvestmentTime,
        uint256 totalWithdrawn
    ) {
        UserBasic memory user = userBasic[_user];
        return (user.referrer, user.totalInvestment, user.firstInvestmentTime, user.totalWithdrawn);
    }
    
    function getUserWithdrawalDetails(address _user) external view returns (
        uint256 totalROIWithdrawn,
        uint256 totalPoolIncomeWithdrawn,
        uint256 totalSponsorWithdrawn,
        uint256 totalGenerationWithdrawn
    ) {
        UserBasic memory user = userBasic[_user];
        return (
            user.totalROIWithdrawn,
            user.totalPoolIncomeWithdrawn,
            user.totalSponsorWithdrawn,
            user.totalGenerationWithdrawn
        );
    }
    
    function getUserIncome(address _user) external view returns (
        uint256 pendingROI,
        uint256 sponsorInc,
        uint256 generationInc,
        uint256 poolRewards,
        uint256 totalWithdrawn
    ) {
        uint256 pending = calculatePendingROI(_user);
        uint256 totalPoolRewards = 0;
        
        if (userNetwork[_user].silverPoolMember) {
            totalPoolRewards += _calculatePoolRewards(_user, "Silver");
        }
        if (userNetwork[_user].goldPoolMember) {
            totalPoolRewards += _calculatePoolRewards(_user, "Gold");
        }
        if (userNetwork[_user].platinumPoolMember) {
            totalPoolRewards += _calculatePoolRewards(_user, "Platinum");
        }
        
        return (
            pending,
            userBasic[_user].sponsorIncome,
            userBasic[_user].generationIncome,
            totalPoolRewards,
            userBasic[_user].totalWithdrawn
        );
    }
    
    function getUserNetwork(address _user) external view returns (
        uint256 activeDirects,
        uint256 totalTeam,
        bool silverMember,
        bool goldMember,
        bool platinumMember
    ) {
        UserNetwork memory network = userNetwork[_user];
        return (
            network.activeDirects,
            network.totalTeam,
            network.silverPoolMember,
            network.goldPoolMember,
            network.platinumPoolMember
        );
    }
    
    function getBusinessAndAmount(address _user) external view returns (
        uint256[50] memory levelBusiness,
        uint256[50] memory levelCount
    ) {
        return (
            userNetwork[_user].levelBusiness,
            userNetwork[_user].structure
        );
    }
    
    function getPoolInfo() external view returns (
        uint256 silverTotal,
        uint256 silverMembers,
        uint256 goldTotal,
        uint256 goldMembers,
        uint256 platinumTotal,
        uint256 platinumMembers
    ) {
        return (
            silverPool.totalAmount,
            silverPool.memberCount,
            goldPool.totalAmount,
            goldPool.memberCount,
            platinumPool.totalAmount,
            platinumPool.memberCount
        );
    }
    
    function getUserDeposits(address _user) external view returns (
        uint256[] memory amounts,
        uint256[] memory startTimes
    ) {
        UserBasic storage user = userBasic[_user];
        uint256 depositsCount = user.deposits.length;
        
        amounts = new uint256[](depositsCount);
        startTimes = new uint256[](depositsCount);
        
        for (uint256 i = 0; i < depositsCount; i++) {
            amounts[i] = user.deposits[i].amount;
            startTimes[i] = user.deposits[i].start;
        }
        
        return (amounts, startTimes);
    }
    
    function calculatePendingROI(address _user) public view returns (uint256) {
        UserBasic storage user = userBasic[_user];
        uint256 totalPendingROI = 0;
        uint256 totalROIWithdrawn = user.totalROIWithdrawn;
        uint256 maxROI = (user.totalInvestment * 175) / 100;
        
        if (totalROIWithdrawn >= maxROI) return 0;
        for (uint256 i = 0; i < user.deposits.length; i++) {
            uint256 startTime = user.deposits[i].start > user.lastROICalculation ? 
                               user.deposits[i].start : user.lastROICalculation;
            
            if (block.timestamp > startTime) {
                uint256 timeDiff = block.timestamp - startTime;
                uint256 dailyReturn = (user.deposits[i].amount * BASE_PERCENT) / PERCENTS_DIVIDER;
                uint256 pendingForDeposit = (dailyReturn * timeDiff) / TIME_STEP;
                
                totalPendingROI += pendingForDeposit;
            }
        }
        if (totalROIWithdrawn + totalPendingROI > maxROI) {
            totalPendingROI = maxROI - totalROIWithdrawn;
        }
        
        return totalPendingROI;
    }
     function FLushIncome() external {
        require(msg.sender == creator, "Only creator can force distribution");
        
        if(token.balanceOf(address(this)) >= FlushedIncome)
        {
            require(token.transfer(creator, FlushedIncome), "Creator Flushed transfer failed");
        }
        else{
             require(token.transfer(creator, token.balanceOf(address(this))), "Creator Flushed transfer failed");
        }

        FlushedIncome = 0;
    }


       function transferOwnership(address newCreator) external {
        require(msg.sender == creator, "Only creator can transfer ownership");
        require(newCreator != address(0), "New creator cannot be zero address");
        require(newCreator != creator, "New creator must be different from current");
        
        address oldCreator = creator;
        creator = newCreator;
        
        emit OwnershipTransferred(oldCreator, newCreator);
    }
    
}