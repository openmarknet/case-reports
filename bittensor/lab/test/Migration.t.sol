// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.35;

import {Accounts} from "contracts/Accounts.sol";
import {AccountsGuarded} from "contracts/AccountsGuarded.sol";
import {AccountsDelayed} from "contracts/AccountsDelayed.sol";
import {ToyChecker, Proof} from "contracts/ToyChecker.sol";
import {ToyCheckerRepaired} from "contracts/ToyCheckerRepaired.sol";
import {CLOCK, expectReason, falseProof, honestProof, Sleeper, Person} from "test/Helpers.sol";

contract MigrationTest {
    /// Only the sleeping owner knows this seed. The attack never reads it.
    bytes32 constant OWNER_SEED = keccak256("the seed of the sleeping owner");
    bytes32 constant ATTACKER_SEED = keccak256("any seed the attacker likes");

    Sleeper sleeper = new Sleeper();

    function openAccount(Accounts target) internal returns (uint256 id) {
        return sleeper.open{value: 5 ether}(target, OWNER_SEED);
    }

    /// The attack. It reverts when the attacker does not get what the attack is after.
    /// It uses only what everyone can see: the number and the lock of the account.
    function attack(Accounts target, uint256 id) external {
        (, uint128 lock, ) = target.accounts(id);
        Person attacker = new Person();
        attacker.migrate(target, id, falseProof(lock, ATTACKER_SEED));
        attacker.takeAll(target, id);
        require(address(attacker).balance == 5 ether, "the attacker did not get the money");
    }

    function expectAttackFails(Accounts target, uint256 id, string memory expected) internal {
        try this.attack(target, id) {
            revert("the attack still works");
        } catch Error(string memory reason) {
            expectReason(reason, expected);
        }
        (address owner, , uint256 balance) = target.accounts(id);
        require(owner == address(sleeper) && balance == 5 ether, "the account changed");
    }

    function requireOwnerHasMoney(Accounts target, uint256 id, Person newKey) internal {
        newKey.takeAll(target, id);
        require(address(newKey).balance == 5 ether, "the owner could not use the account");
    }

    // The attack

    function test_attack_takes_over_a_sleeping_account() external {
        Accounts target = new Accounts(new ToyChecker());
        this.attack(target, openAccount(target));
    }

    // Repair 1: the range check

    function test_same_attack_fails_on_repaired_checker() external {
        Accounts target = new Accounts(new ToyCheckerRepaired());
        expectAttackFails(target, openAccount(target), "the proof does not fit");
    }

    function test_same_attack_fails_on_repaired_checker_during_a_freeze() external {
        Accounts target = new Accounts(new ToyCheckerRepaired());
        uint256 id = openAccount(target);
        target.setFrozen(true);
        expectAttackFails(target, id, "the proof does not fit");
    }

    function test_migration_still_works_with_repaired_checker() external {
        Accounts target = new Accounts(new ToyCheckerRepaired());
        uint256 id = openAccount(target);
        Person newKey = new Person();
        newKey.migrate(target, id, honestProof(OWNER_SEED));
        requireOwnerHasMoney(target, id, newKey);
    }

    // The freeze guard, with the broken checker still in place

    function test_same_attack_fails_on_freeze_guard_while_nothing_is_frozen() external {
        Accounts target = new AccountsGuarded(new ToyChecker());
        expectAttackFails(target, openAccount(target), "only during a freeze");
    }

    function test_attack_works_again_during_a_freeze() external {
        Accounts target = new AccountsGuarded(new ToyChecker());
        uint256 id = openAccount(target);
        target.setFrozen(true);
        this.attack(target, id);
    }

    function test_migration_still_works_with_freeze_guard_during_a_freeze() external {
        Accounts target = new AccountsGuarded(new ToyChecker());
        uint256 id = openAccount(target);
        target.setFrozen(true);
        Person newKey = new Person();
        newKey.migrateDuringFreeze(target, id, honestProof(OWNER_SEED));
        requireOwnerHasMoney(target, id, newKey);
    }

    // The delay with a veto, with the broken checker still in place

    function requestFalsely(AccountsDelayed target, uint256 id) internal returns (Person attacker) {
        (, uint128 lock, ) = target.accounts(id);
        attacker = new Person();
        attacker.migrate(target, id, falseProof(lock, ATTACKER_SEED));
    }

    function test_same_attack_gets_no_money_before_the_delay_is_over() external {
        AccountsDelayed target = new AccountsDelayed(new ToyChecker());
        uint256 id = openAccount(target);
        expectAttackFails(target, id, "only the owner");
        requestFalsely(target, id);
        CLOCK.warp(block.timestamp + target.DELAY() - 1);
        try target.finish(id) {
            revert("the migration finished too early");
        } catch Error(string memory reason) {
            expectReason(reason, "the delay is not over");
        }
    }

    function test_veto_by_the_old_key_stops_the_attack() external {
        AccountsDelayed target = new AccountsDelayed(new ToyChecker());
        uint256 id = openAccount(target);
        requestFalsely(target, id);
        sleeper.veto(target, id);
        CLOCK.warp(block.timestamp + target.DELAY());
        try target.finish(id) {
            revert("the attack still works");
        } catch Error(string memory reason) {
            expectReason(reason, "no open request");
        }
        (address owner, , uint256 balance) = target.accounts(id);
        require(owner == address(sleeper) && balance == 5 ether, "the account changed");
    }

    /// The weak part of the delay: an owner who stays asleep loses the account two days later.
    function test_attack_works_after_the_delay_when_nobody_vetoes() external {
        AccountsDelayed target = new AccountsDelayed(new ToyChecker());
        uint256 id = openAccount(target);
        Person attacker = requestFalsely(target, id);
        CLOCK.warp(block.timestamp + target.DELAY());
        target.finish(id);
        attacker.takeAll(target, id);
        require(address(attacker).balance == 5 ether, "the attacker did not get the money");
    }

    function test_migration_still_works_with_delay() external {
        AccountsDelayed target = new AccountsDelayed(new ToyChecker());
        uint256 id = openAccount(target);
        Person newKey = new Person();
        newKey.migrate(target, id, honestProof(OWNER_SEED));
        CLOCK.warp(block.timestamp + target.DELAY());
        target.finish(id);
        requireOwnerHasMoney(target, id, newKey);
    }
}
