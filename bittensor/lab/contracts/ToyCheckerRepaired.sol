// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.35;

import {IChecker, Proof, P, wordOf} from "contracts/ToyChecker.sol";

// A teaching model. Do not deploy it. See ToyChecker.sol for what it is and what it is not.

/// The same check with one more line.
contract ToyCheckerRepaired is IChecker {
    function check(uint128 lock, Proof calldata proof) external pure returns (bool) {
        // The repair. With "high" below 2 ** 126 the sum stays below 2 ** 254, which is less than P.
        // It can no longer wrap around, so each seed fits exactly one lock.
        if (proof.high >= 2 ** 126) return false;
        return addmod(lock, mulmod(proof.high, 2 ** 128, P), P) == wordOf(proof.seed);
    }
}
