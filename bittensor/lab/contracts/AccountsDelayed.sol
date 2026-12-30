// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.35;

import {Accounts} from "contracts/Accounts.sol";
import {IChecker} from "contracts/ToyChecker.sol";

// A teaching model. Do not deploy it.

/// The same accounts, but a migration waits two days and the old owner key can stop it.
/// This is a second line behind the proof check. It helps only an owner who is watching.
contract AccountsDelayed is Accounts {
    struct Request {
        address newOwner;
        uint256 readyAt;
    }

    uint256 public constant DELAY = 2 days;
    mapping(uint256 => Request) public requests;

    event MigrationRequested(uint256 indexed id, address newOwner, uint256 readyAt);

    constructor(IChecker checker_) Accounts(checker_) {}

    /// A proof that passes now only starts the clock.
    function _accept(uint256 id, address newOwner) internal override {
        require(requests[id].readyAt == 0, "a request is already open");
        requests[id] = Request(newOwner, block.timestamp + DELAY);
        emit MigrationRequested(id, newOwner, block.timestamp + DELAY);
    }

    function veto(uint256 id) external {
        require(msg.sender == accounts[id].owner, "only the owner");
        require(requests[id].readyAt != 0, "no open request");
        delete requests[id];
    }

    function finish(uint256 id) external {
        Request memory request = requests[id];
        require(request.readyAt != 0, "no open request");
        require(block.timestamp >= request.readyAt, "the delay is not over");
        delete requests[id];
        accounts[id].owner = request.newOwner;
    }
}
