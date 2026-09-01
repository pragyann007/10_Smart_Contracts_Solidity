// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.8.2 <0.9.0;

contract Vault {

    struct VaultUser {
        address owner;
        address nominee;
        uint256 money; 
        uint256 timePeriod;
        bool isVaultActive;
        bool exists;
    }

    mapping(address => VaultUser) public vaultOfUser;

    event VaultCreated(address indexed owner, address indexed nominee, uint256 money, uint256 unlockTime);
    event VaultClaimed(address indexed owner, address indexed nominee, uint256 claimedAt, uint256 amount);
    event VaultExtended(address indexed owner, uint256 newUnlockTime);

    modifier validAddress(address addr) {
        require(addr != address(0), "Invalid address");
        _;
    }

    function setVault(address _nominee, uint256 _unlockTimestamp) public payable validAddress(_nominee) {
        require(!vaultOfUser[msg.sender].exists, "Vault already exists");
        require(msg.value > 0, "Must send ETH to deposit");
        require(_unlockTimestamp > block.timestamp, "Unlock timestamp must be in future");

        vaultOfUser[msg.sender] = VaultUser(
            msg.sender,
            _nominee,
            msg.value,
            _unlockTimestamp,
            true,
            true
        );

        emit VaultCreated(msg.sender, _nominee, msg.value, _unlockTimestamp);
    }

    function claim(address _owner) public {
        VaultUser storage vault = vaultOfUser[_owner];

        require(vault.exists, "Vault does not exist");
        require(vault.isVaultActive, "This vault is not active");
        require(vault.nominee == msg.sender, "You are not the nominee");
        require(block.timestamp >= vault.timePeriod, "Unlock time has not passed yet");

        uint256 amountToClaim = vault.money;

        // Effects: Update state BEFORE calling external addresses to prevent reentrancy
        vault.isVaultActive = false;
        vault.money = 0;

        // Interaction
        (bool success, ) = payable(msg.sender).call{value: amountToClaim}("");
        require(success, "Payment failed");

        emit VaultClaimed(_owner, msg.sender, block.timestamp, amountToClaim);
    }

    function extendTimestamp(uint256 _newTimestamp) public {
        VaultUser storage vault = vaultOfUser[msg.sender];

        require(vault.exists, "Vault does not exist");
        require(vault.isVaultActive, "This vault is not active");
        require(block.timestamp < vault.timePeriod, "Vault expired; beneficiary can already claim");
        require(_newTimestamp > vault.timePeriod, "New timestamp must be strictly greater than current unlock time");

        vault.timePeriod = _newTimestamp;

        emit VaultExtended(msg.sender, _newTimestamp);
    }

    function unlockTimestamps(address _address) public view returns (uint256) {
        return vaultOfUser[_address].timePeriod;
    }
}