// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.35;

// A teaching model. Do not deploy it.
//
// This proof check is invented for this lab. It is not RISC Zero's code, it does not follow
// RISC Zero's design, and nothing here can be used on a real receipt. It shows one class of
// mistake: a value inside a proof is used in arithmetic that wraps around, and nobody checks
// that the value is small enough.

/// What a proof consists of here. A real proof would keep the seed hidden. This toy shows it.
struct Proof {
    bytes32 seed;
    uint256 high;
}

interface IChecker {
    function check(uint128 lock, Proof calldata proof) external view returns (bool);
}

// All arithmetic is done modulo this number, so P + 5 counts as 5.
uint256 constant P = 2 ** 255 - 19;

/// Turns a seed into a number below 2 ** 254. Nobody can calculate the seed back from it.
function wordOf(bytes32 seed) pure returns (uint256) {
    return uint256(keccak256(abi.encode(seed))) >> 2;
}

/// The lock of an account is the low half of that number.
function lockOf(bytes32 seed) pure returns (uint128) {
    return uint128(wordOf(seed));
}

/// Answers one question: does this seed belong to this lock?
contract ToyChecker is IChecker {
    function check(uint128 lock, Proof calldata proof) external pure returns (bool) {
        // The mistake: "high" should be the high half of the number, so it should be below 2 ** 126.
        // Nobody checks that. Because the sum wraps around at P, there is a fitting "high" for
        // every lock, and one seed passes for all of them.
        return addmod(lock, mulmod(proof.high, 2 ** 128, P), P) == wordOf(proof.seed);
    }
}
