// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

contract GaslessGuestBook {

    address public owner;
    uint256 public constant MAX_MESSAGE_LENGTH = 100;
    uint256 public constant MAX_NAME_LENGHT = 50;

    error AlreadySigned();
    error MessageTooLong();
    error NameTooLong();
    error EmptyMessage();
    error EmptyName();
    error Unauthorized();
    error EntryNotFound();
    
    constructor(address _owner) {
        owner = _owner;
    }

    modifier ownerOnly() {
        if(msg.sender != owner) revert Unauthorized();
        _;
    }
   
    struct GuestbookEntry {
        string message;
        string name;
        uint256 timestamp;
        address signer;
    }

    GuestbookEntry[] public entries;
    mapping(address => bool) public hasSigned;
    mapping(address => uint256) public signerIndex;


    event Signed (
        address indexed signer,
        string name,
        string message,
        uint256 entryId
    );

    event RemovedEntry(
        uint256 indexed removedEntryId,   
        address indexed targetedSigner           
    );


    function sign( string calldata _name, string calldata _message ) public {
        
        if(hasSigned[msg.sender] == true) revert AlreadySigned();

        if(bytes(_name).length == 0) revert EmptyName();

        if(bytes(_message).length == 0) revert EmptyMessage();

        if(bytes(_name).length > MAX_NAME_LENGHT) revert NameTooLong();

        if(bytes(_message).length > MAX_MESSAGE_LENGTH) revert MessageTooLong();

        uint256 entryId = entries.length;
        entries.push(GuestbookEntry({
            message: _message,
            name: _name,
            timestamp: block.timestamp,
            signer: msg.sender    
        }));

        hasSigned[msg.sender] = true;
        signerIndex[msg.sender] = entryId;

        emit Signed(msg.sender, _name, _message, entryId);
    }

    function totalEntries() public view returns(uint256) {
        return entries.length;
    }

    function getEntries(uint256 offset, uint256 limit) public view returns (GuestbookEntry[] memory result){
        
        uint256 total = entries.length;

        if (offset >= total) return new GuestbookEntry[](0);

        uint256 end   = total - offset;
        uint256 start = end > limit ? end - limit : 0;
        uint256 count = end - start;

        result = new GuestbookEntry[](count);
        for (uint256 i = 0; i < count; i++) {
            result[i] = entries[start + i];
        }

        // reverse so newest comes first
        for (uint256 i = 0; i < count / 2; i++) {
            GuestbookEntry memory tmp        = result[i];
            result[i]               = result[count - 1 - i];
            result[count - 1 - i]   = tmp;
        }
    }

    function removeEntry( uint256 entryId) public ownerOnly(){

        if (entryId >= entries.length) revert EntryNotFound();

        address targetedId = entries[entryId].signer;
        delete signerIndex[targetedId];
        delete hasSigned[targetedId];

        if(entryId != entries.length - 1) {
            entries[entryId] = entries[entries.length - 1];
            signerIndex[entries[entryId].signer] = entryId;
        }
        
        entries.pop();      

        emit RemovedEntry(entryId, targetedId);
        
    }

    
}
