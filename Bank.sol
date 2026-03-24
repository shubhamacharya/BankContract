// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/*
===========================================================
🧠 SOLIDITY CHEAT SHEET (WITH SIBLINGS & CONTEXT)
===========================================================

📦 1. CONTRACT
-----------------------------------------------------------
- contract: Blueprint of smart contract
- interface: Only function signatures (no logic)
- library: Reusable logic, no state, gas efficient

📊 2. STATE VARIABLES (Storage - Persistent)
-----------------------------------------------------------
- Stored on blockchain (costly)
- Types:
    uint256 → numbers
    address → wallet/contract address
    string → dynamic text
    bool → true/false
    enum → predefined states
    struct → custom data grouping
    mapping → key-value store

Siblings:
- constant → fixed at compile time (cheapest)
- immutable → set once in constructor
- regular → stored in storage (costly)

📍 Data Locations:
- storage → permanent (state variables)
- memory → temporary (function execution)
- calldata → read-only external input (cheapest)

-----------------------------------------------------------
⚙️ 3. FUNCTIONS
-----------------------------------------------------------
function <name>() <visibility> <mutability>

Visibility:
- public → inside + external
- external → only outside (cheaper)
- internal → inside + inherited
- private → only inside contract

Mutability:
- view → read-only
- pure → no read/write
- payable → can receive ETH

-----------------------------------------------------------
🧱 4. MODIFIERS
-----------------------------------------------------------
Reusable preconditions

Example:
modifier onlyAdmin() {
    require(msg.sender == owner);
    _;
}

Siblings:
- require() → validate condition
- assert() → internal checks
- revert() → manual revert

-----------------------------------------------------------
📡 5. EVENTS
-----------------------------------------------------------
Used for logging (cheaper than storage)

event Transfer(address indexed from, address indexed to, uint256 value);

Siblings:
- emit → trigger event
- indexed → searchable fields (max 3)

-----------------------------------------------------------
💰 6. GLOBAL VARIABLES
-----------------------------------------------------------
msg.sender → caller address
msg.value → ETH sent
block.timestamp → current time
address(this) → current contract

-----------------------------------------------------------
🔁 7. CONTROL FLOW
-----------------------------------------------------------
if / else
for loop
unchecked → skip overflow check (gas optimization)

-----------------------------------------------------------
🛡️ 8. SECURITY PATTERNS
-----------------------------------------------------------
CEI Pattern:
1. Checks
2. Effects (state update)
3. Interactions (external calls)

Avoid:
- Reentrancy
- Unchecked external calls

-----------------------------------------------------------
🔗 9. LIBRARIES
-----------------------------------------------------------
- No storage
- Reusable
- Gas efficient

-----------------------------------------------------------
📚 10. ARRAY & MAPPING
-----------------------------------------------------------
array → ordered list
mapping → hash table (no iteration directly)

===========================================================
*/


// =======================
// Library
// =======================
library BankUtils {
    function isEligibleForLoan(uint256 balance, uint256 threshold)
        internal
        pure
        returns (bool)
    {
        return balance >= threshold;
    }
}


// =======================
// Contract
// =======================
contract Bank {

    // =======================
    // STATE VARIABLES
    // =======================
    string public bankName;              // Storage (string)
    address public immutable owner;     // Immutable (set once)
    uint256 public minimumBal;          // Storage

    uint256 public constant MAX_ACCOUNTS = 1000; // Constant

    uint256 public immutable bankCreationTime;

    // =======================
    // ENUM (Finite States)
    // =======================
    enum AccountStatus {
        Inactive,
        Active,
        Frozen,
        Closed
    }

    // =======================
    // STRUCT (Custom Type)
    // =======================
    struct Account {
        uint256 balance;
        AccountStatus status;
    }

    // =======================
    // MAPPING + ARRAY
    // =======================
    mapping(address => Account) public accounts; // Key-value store
    address[] public accountNumbers;             // Iterable list

    // =======================
    // EVENTS
    // =======================
    event Deposit(address indexed from, address indexed to, uint256 value);
    event Withdraw(address indexed from, uint256 value);
    event AccountCreated(address indexed user, uint256 balance);
    event AccountStatusUpdate(address indexed accountId, AccountStatus state);

    // =======================
    // MODIFIERS
    // =======================
    modifier onlyAdmin() {
        require(msg.sender == owner, "Not Admin");
        _;
    }

    modifier onlyActiveAccount() {
        require(accounts[msg.sender].status == AccountStatus.Active, "Not active");
        _;
    }

    // =======================
    // CONSTRUCTOR
    // =======================
    constructor(string memory _bankName, uint256 _minBal) {
        bankName = _bankName;
        owner = msg.sender;
        minimumBal = _minBal * 1 ether;
        bankCreationTime = block.timestamp;
    }

    // =======================
    // FUNCTIONS
    // =======================
    function createNewAccount() external payable {
        require(accountNumbers.length < MAX_ACCOUNTS, "Max reached");
        require(accounts[msg.sender].status == AccountStatus.Inactive, "Exists");
        require(msg.value >= minimumBal, "Low balance");

        accounts[msg.sender] = Account(msg.value, AccountStatus.Active);
        accountNumbers.push(msg.sender);

        emit AccountCreated(msg.sender, msg.value);
    }

    function deposit(address recipient) external payable {
        require(msg.value > 0, "Zero");
        require(accounts[recipient].status == AccountStatus.Active, "Inactive");

        accounts[recipient].balance += msg.value;

        emit Deposit(msg.sender, recipient, msg.value);
    }

    function withdraw(uint256 _amount) external onlyActiveAccount {
        Account storage user = accounts[msg.sender];

        require(user.balance >= _amount, "Insufficient");
        require(user.balance - _amount >= minimumBal, "Min violation");

        // CEI Pattern
        user.balance -= _amount;

        (bool success,) = payable(msg.sender).call{value: _amount}("");
        require(success, "Transfer failed");

        emit Withdraw(msg.sender, _amount);
    }

    function transferTo(address _to, uint256 _amount) external onlyActiveAccount {
        Account storage sender = accounts[msg.sender];
        Account storage receiver = accounts[_to];

        require(receiver.status == AccountStatus.Active, "Receiver inactive");
        require(sender.balance >= _amount, "Low balance");

        sender.balance -= _amount;
        receiver.balance += _amount;

        emit Deposit(msg.sender, _to, _amount);
    }

    // =======================
    // ADMIN FUNCTIONS
    // =======================
    function updateMinimumBalance(uint256 _miniBal) external onlyAdmin {
        minimumBal = _miniBal * 1 ether;
    }

    function updateAccountStatus(address _user, AccountStatus _status) external onlyAdmin {
        accounts[_user].status = _status;
        emit AccountStatusUpdate(_user, _status);
    }

    // =======================
    // VIEW FUNCTIONS
    // =======================
    function getBalanceOfAccount(address accountHolder) external view returns (uint256) {
        return accounts[accountHolder].balance;
    }

    function checkLoanEligibility() external view returns (bool) {
        return BankUtils.isEligibleForLoan(
            accounts[msg.sender].balance,
            minimumBal
        );
    }

    // =======================
    // SPECIAL FUNCTIONS
    // =======================
    receive() external payable {
        if (accounts[msg.sender].status == AccountStatus.Active) {
            accounts[msg.sender].balance += msg.value;
            emit Deposit(msg.sender, msg.sender, msg.value);
        }
    }

    fallback() external payable {
        if (accounts[msg.sender].status == AccountStatus.Active) {
            accounts[msg.sender].balance += msg.value;
            emit Deposit(msg.sender, msg.sender, msg.value);
        }
    }
}