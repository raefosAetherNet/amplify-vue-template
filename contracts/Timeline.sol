// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title Timeline
 * @dev Immutable timeline for UAP/NHI expert discussions
 * Stores entry metadata, verification votes, and maintains chain integrity
 */
contract Timeline is Ownable {
    
    // Timeline entry structure
    struct Entry {
        uint256 id;
        address author;
        string contentHash; // IPFS hash
        uint256 timestamp;
        bytes32 previousHash;
        uint256 cost;
        uint256 verifications;
        uint256 totalVoters;
        mapping(address => bool) hasVoted;
        string mediaHash; // IPFS hash of attached media
        string title;
    }
    
    // Storage
    mapping(uint256 => Entry) public entries;
    uint256 public entryCount = 0;
    bytes32 public lastEntryHash;
    
    // Cost for creating timeline entries (set in UAPCoin)
    address public uapcoinAddress;
    
    // Event log
    event EntryCreated(
        uint256 indexed entryId,
        address indexed author,
        string title,
        uint256 timestamp,
        uint256 cost
    );
    
    event EntryVerified(
        uint256 indexed entryId,
        address indexed verifier,
        uint256 verificationCount
    );
    
    event EntryRejected(
        uint256 indexed entryId,
        address indexed rejector,
        uint256 rejectionCount
    );
    
    constructor(address _uapcoinAddress) Ownable(msg.sender) {
        uapcoinAddress = _uapcoinAddress;
    }
    
    /**
     * @dev Create a new timeline entry
     * @param title Entry title
     * @param contentHash IPFS hash of content
     * @param mediaHash IPFS hash of media (optional)
     * @param author Address of author
     * @param cost Cost deducted in UAPCoins
     */
    function createEntry(
        string memory title,
        string memory contentHash,
        string memory mediaHash,
        address author,
        uint256 cost
    ) external onlyOwner returns (uint256) {
        require(author != address(0), "Invalid author");
        require(bytes(contentHash).length > 0, "Content hash required");
        
        uint256 entryId = entryCount++;
        
        Entry storage newEntry = entries[entryId];
        newEntry.id = entryId;
        newEntry.author = author;
        newEntry.contentHash = contentHash;
        newEntry.mediaHash = mediaHash;
        newEntry.title = title;
        newEntry.timestamp = block.timestamp;
        newEntry.cost = cost;
        newEntry.previousHash = lastEntryHash;
        
        // Update chain hash
        lastEntryHash = keccak256(abi.encodePacked(
            entryId,
            author,
            contentHash,
            block.timestamp,
            lastEntryHash
        ));
        
        emit EntryCreated(entryId, author, title, block.timestamp, cost);
        
        return entryId;
    }
    
    /**
     * @dev Verify/endorse a timeline entry
     * @param entryId ID of the entry to verify
     */
    function verifyEntry(uint256 entryId) external {
        require(entryId < entryCount, "Entry does not exist");
        
        Entry storage entry = entries[entryId];
        require(!entry.hasVoted[msg.sender], "Already voted on this entry");
        require(msg.sender != entry.author, "Author cannot verify own entry");
        
        entry.hasVoted[msg.sender] = true;
        entry.verifications++;
        entry.totalVoters++;
        
        emit EntryVerified(entryId, msg.sender, entry.verifications);
    }
    
    /**
     * @dev Reject/dispute a timeline entry
     * @param entryId ID of the entry to reject
     */
    function rejectEntry(uint256 entryId) external {
        require(entryId < entryCount, "Entry does not exist");
        
        Entry storage entry = entries[entryId];
        require(!entry.hasVoted[msg.sender], "Already voted on this entry");
        require(msg.sender != entry.author, "Author cannot reject own entry");
        
        entry.hasVoted[msg.sender] = true;
        entry.totalVoters++;
        
        emit EntryRejected(entryId, msg.sender, entry.totalVoters - entry.verifications);
    }
    
    /**
     * @dev Get entry details
     * @param entryId ID of the entry
     */
    function getEntry(uint256 entryId) external view returns (
        address author,
        string memory title,
        string memory contentHash,
        string memory mediaHash,
        uint256 timestamp,
        uint256 verifications,
        uint256 totalVoters,
        uint256 cost
    ) {
        require(entryId < entryCount, "Entry does not exist");
        
        Entry storage entry = entries[entryId];
        return (
            entry.author,
            entry.title,
            entry.contentHash,
            entry.mediaHash,
            entry.timestamp,
            entry.verifications,
            entry.totalVoters,
            entry.cost
        );
    }
    
    /**
     * @dev Get verification score for an entry (0-100%)
     * @param entryId ID of the entry
     */
    function getVerificationScore(uint256 entryId) external view returns (uint256) {
        require(entryId < entryCount, "Entry does not exist");
        
        Entry storage entry = entries[entryId];
        
        if (entry.totalVoters == 0) {
            return 0;
        }
        
        return (entry.verifications * 100) / entry.totalVoters;
    }
    
    /**
     * @dev Check if user has voted on entry
     * @param entryId ID of the entry
     * @param voter Address of potential voter
     */
    function hasVoted(uint256 entryId, address voter) external view returns (bool) {
        require(entryId < entryCount, "Entry does not exist");
        return entries[entryId].hasVoted[voter];
    }
    
    /**
     * @dev Get the current chain hash (for verification)
     */
    function getChainHash() external view returns (bytes32) {
        return lastEntryHash;
    }
    
    /**
     * @dev Get total number of entries
     */
    function getTotalEntries() external view returns (uint256) {
        return entryCount;
    }
}
