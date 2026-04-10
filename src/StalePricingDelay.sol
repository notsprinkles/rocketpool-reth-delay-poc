// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract StalePricingDelay {
    mapping(address => uint256) public balances;
    mapping(bytes32 => uint256) internal uintStorage;

    uint256 public depositDelay;

    // Snapshot-style accounting
    uint256 public totalEthBalance;
    uint256 public totalRethSupply;

    constructor(
        uint256 _depositDelay,
        uint256 _totalEthBalance,
        uint256 _totalRethSupply
    ) {
        depositDelay = _depositDelay;
        totalEthBalance = _totalEthBalance;
        totalRethSupply = _totalRethSupply;
    }

    function setSnapshot(uint256 _totalEthBalance, uint256 _totalRethSupply) external {
        totalEthBalance = _totalEthBalance;
        totalRethSupply = _totalRethSupply;
    }

    function getRethValue(uint256 ethAmount) public view returns (uint256) {
        if (totalRethSupply == 0) return ethAmount;
        require(totalEthBalance > 0, "bad snapshot");
        return ethAmount * totalRethSupply / totalEthBalance;
    }

    function getEthValue(uint256 rethAmount) public view returns (uint256) {
        if (totalRethSupply == 0) return rethAmount;
        return rethAmount * totalEthBalance / totalRethSupply;
    }

    function deposit() external payable {
        require(msg.value > 0, "no value");

        uint256 minted = getRethValue(msg.value);
        require(minted > 0, "zero mint");

        balances[msg.sender] += minted;

        // BUG: missing write
        // bytes32 key = keccak256(abi.encodePacked("user.deposit.block", msg.sender));
        // uintStorage[key] = block.number;
    }

    function burn(uint256 rethAmount) external returns (uint256 ethOut) {
        _beforeTokenTransfer(msg.sender);
        require(balances[msg.sender] >= rethAmount, "insufficient");

        ethOut = getEthValue(rethAmount);
        balances[msg.sender] -= rethAmount;
    }

    function transferOut(address to, uint256 amount) external {
        _beforeTokenTransfer(msg.sender);
        require(balances[msg.sender] >= amount, "insufficient");

        balances[msg.sender] -= amount;
        balances[to] += amount;
    }

    function _beforeTokenTransfer(address from) internal {
        if (from != address(0)) {
            bytes32 key = keccak256(abi.encodePacked("user.deposit.block", from));
            uint256 lastDepositBlock = uintStorage[key];

            if (lastDepositBlock > 0) {
                uint256 blocksPassed = block.number - lastDepositBlock;
                require(blocksPassed > depositDelay, "Not enough time has passed since deposit");
                delete uintStorage[key];
            }
        }
    }

    function getStoredDepositBlock(address user) external view returns (uint256) {
        bytes32 key = keccak256(abi.encodePacked("user.deposit.block", user));
        return uintStorage[key];
    }
}