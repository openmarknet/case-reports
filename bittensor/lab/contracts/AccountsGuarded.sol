// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.35;

import {Accounts} from "contracts/Accounts.sol";
import {IChecker, Proof} from "contracts/ToyChecker.sol";

// A teaching model. Do not deploy it.

/// The same accounts, but every migration needs the freeze. The proof check is not touched,
/// so a broken checker is still broken during a freeze.
contract AccountsGuarded is Accounts {
    constructor(IChecker checker_) Accounts(checker_) {}

    function migrateAnytime(uint256 id, address newOwner, Proof calldata proof) external override {
        require(frozen, "only during a freeze");
        _migrate(id, newOwner, proof);
    }
}
