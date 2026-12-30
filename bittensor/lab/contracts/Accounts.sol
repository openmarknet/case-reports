// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.35;

import {IChecker, Proof} from "contracts/ToyChecker.sol";

// A teaching model. Do not deploy it. It copies one idea from the public migration code of
// Bittensor: some migrations need an emergency freeze, others do not, and all of them trust a proof.

contract Accounts {
    struct Account {
        address owner;
        uint128 lock;
        uint256 balance;
    }

    IChecker public immutable checker;
    address public immutable guardian;
    bool public frozen;
    Account[] public accounts;

    constructor(IChecker checker_) {
        checker = checker_;
        guardian = msg.sender;
    }

    /// Opens an account. The lock is made from a seed that only the owner knows.
    function open(uint128 lock) external payable returns (uint256 id) {
        accounts.push(Account(msg.sender, lock, msg.value));
        return accounts.length - 1;
    }

    function pay(uint256 id, address payable to, uint256 amount) external {
        require(msg.sender == accounts[id].owner, "only the owner");
        accounts[id].balance -= amount;
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "the payment failed");
    }

    function setFrozen(bool frozen_) external {
        require(msg.sender == guardian, "only the guardian");
        frozen = frozen_;
    }

    /// The guarded migration. It works only during an emergency freeze.
    function migrateDuringFreeze(uint256 id, address newOwner, Proof calldata proof) external {
        require(frozen, "only during a freeze");
        _migrate(id, newOwner, proof);
    }

    /// The unguarded migration. It works at any time, for any caller with a proof that passes.
    function migrateAnytime(uint256 id, address newOwner, Proof calldata proof) external virtual {
        _migrate(id, newOwner, proof);
    }

    /// Both migrations end here. The proof is the only thing that protects the account.
    function _migrate(uint256 id, address newOwner, Proof calldata proof) internal {
        require(checker.check(accounts[id].lock, proof), "the proof does not fit");
        _accept(id, newOwner);
    }

    function _accept(uint256 id, address newOwner) internal virtual {
        accounts[id].owner = newOwner;
    }
}
