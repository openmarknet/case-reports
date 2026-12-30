// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.35;

import {Accounts} from "contracts/Accounts.sol";
import {AccountsDelayed} from "contracts/AccountsDelayed.sol";
import {Proof, P, wordOf, lockOf} from "contracts/ToyChecker.sol";

/// The one Foundry helper this lab needs: it moves the clock of the test forward.
interface Clock {
    function warp(uint256 time) external;
}

Clock constant CLOCK = Clock(address(uint160(uint256(keccak256("hevm cheat code")))));

/// Stops the test when a call failed for another reason than the expected one.
function expectReason(string memory got, string memory expected) pure {
    require(keccak256(bytes(got)) == keccak256(bytes(expected)), string.concat("it failed for another reason: ", got));
}

/// The proof a real owner makes from the right seed.
function honestProof(bytes32 seed) pure returns (Proof memory) {
    return Proof(seed, wordOf(seed) >> 128);
}

/// The false proof against the toy checker. It takes any seed and solves for the "high" that fits
/// the lock of somebody else. This is school arithmetic on our own invented check.
function falseProof(uint128 lock, bytes32 anySeed) view returns (Proof memory) {
    uint256 rest = addmod(wordOf(anySeed), P - lock, P);
    return Proof(anySeed, mulmod(rest, inverse(2 ** 128), P));
}

/// 1 / x modulo P, with the built-in power function of the EVM.
function inverse(uint256 x) view returns (uint256) {
    (bool ok, bytes memory result) = address(5).staticcall(abi.encode(32, 32, 32, x, P - 2, P));
    require(ok, "the power function failed");
    return abi.decode(result, (uint256));
}

/// An owner who opens an account and then does nothing.
contract Sleeper {
    function open(Accounts accounts, bytes32 seed) external payable returns (uint256 id) {
        return accounts.open{value: msg.value}(lockOf(seed));
    }

    function veto(AccountsDelayed accounts, uint256 id) external {
        accounts.veto(id);
    }
}

/// Anyone who is not the old owner: the attacker in one test, the new key of the real owner in another.
contract Person {
    function migrate(Accounts accounts, uint256 id, Proof calldata proof) external {
        accounts.migrateAnytime(id, address(this), proof);
    }

    function migrateDuringFreeze(Accounts accounts, uint256 id, Proof calldata proof) external {
        accounts.migrateDuringFreeze(id, address(this), proof);
    }

    function takeAll(Accounts accounts, uint256 id) external {
        (, , uint256 balance) = accounts.accounts(id);
        accounts.pay(id, payable(address(this)), balance);
    }

    receive() external payable {}
}
