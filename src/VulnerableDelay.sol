// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract VulnerableDelay {
    mapping(address => uint256) public balances;
    mapping(bytes32 => uint256) internal uintStorage;

    uint256 public depositDelay;

    constructor(uint256 _depositDelay) {
        depositDelay = _depositDelay;
    }

    function deposit() external payable {
        require(msg.value > 0, "no value");
        balances[msg.sender] += msg.value;

        //BUG: deposit block NEVER set
        //bytes32 key = keccak256(abi.encodePacked("user.deposit.block", msg.sender));
        //uintStorage[key] = block.number;
    }

    function transferOut(address to, uint256 amount) external {
        _beforeTokenTransfer(msg.sender);
        require(balances[msg.sender] >= amount, "insufficient");
        balances[msg.sender] -= amount;
        balances[to] += amount;
    }

    function burn(uint256 amount) external {
        _beforeTokenTransfer(msg.sender);
        require(balances[msg.sender] >= amount, "insufficient");
        balances[msg.sender] -= amount;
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