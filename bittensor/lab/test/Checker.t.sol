// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.35;

import {ToyChecker, Proof, P, wordOf, lockOf} from "contracts/ToyChecker.sol";
import {ToyCheckerRepaired} from "contracts/ToyCheckerRepaired.sol";
import {falseProof, honestProof} from "test/Helpers.sol";

contract CheckerTest {
    ToyChecker broken = new ToyChecker();
    ToyCheckerRepaired repaired = new ToyCheckerRepaired();

    /// The mistake in one place: one seed passes for its own lock and for any other lock.
    /// The repaired checker accepts the first and refuses the second.
    function testFuzz_false_proof_passes_only_the_broken_checker(uint128 lock, bytes32 anySeed) external view {
        if (lock == lockOf(anySeed)) return;
        Proof memory wrong = falseProof(lock, anySeed);
        require(broken.check(lock, wrong), "the broken checker refused the false proof");
        require(!repaired.check(lock, wrong), "the repaired checker accepted the false proof");
    }

    /// Free choice of all three values. Whatever passes must be the one right answer for the seed.
    function testFuzz_no_wrong_input_passes_the_repaired_checker(uint128 lock, bytes32 seed, uint256 high) external view {
        requireOnlyRightInputPasses(lock, seed, high);
        // Random values almost never come close, so the near misses are tried as well.
        uint256 right = wordOf(seed) >> 128;
        requireOnlyRightInputPasses(lockOf(seed), seed, high);
        requireOnlyRightInputPasses(lock, seed, right);
        requireOnlyRightInputPasses(lock, seed, high % 2 ** 126);
        requireOnlyRightInputPasses(lockOf(seed), seed, right + P);
        requireOnlyRightInputPasses(lockOf(seed), seed, right + 1);
        unchecked {
            requireOnlyRightInputPasses(lockOf(seed) + 1, seed, right);
        }
    }

    function requireOnlyRightInputPasses(uint128 lock, bytes32 seed, uint256 high) internal view {
        bool isRight = lock == lockOf(seed) && high == wordOf(seed) >> 128;
        require(repaired.check(lock, Proof(seed, high)) == isRight, "the repaired checker gave the wrong answer");
    }

    function testFuzz_every_honest_proof_passes_both_checkers(bytes32 seed) external view {
        require(broken.check(lockOf(seed), honestProof(seed)), "the broken checker refused an honest proof");
        require(repaired.check(lockOf(seed), honestProof(seed)), "the repaired checker refused an honest proof");
    }
}
