# Test lab: what happens when a migration trusts a broken proof check

This lab is a small teaching model. We wrote all of its code ourselves. It shows the kind of mistake suspected behind the Bittensor exploit of 30 December 2026. The official cause was not confirmed when we wrote it.

Result on 30 December 2026: **14 of 14 tests passed**, with Foundry 1.5.1 and Solidity 0.8.35. The three fuzz tests ran 10,000 rounds each. A passed test means that the sentence next to it held. For some tests, that sentence says the attack works.

## Run it

```bash
forge test --offline
```

Offline mode needs Solidity 0.8.35 already installed on your computer. If it is missing, run `forge test` once and Foundry downloads it.

## The model in short

An account has a balance, an owner key and a lock. The lock is made from a seed that only the owner knows. A migration gives the account a new owner key, and a proof check decides who may do that.

The toy check splits a number into a low half and a high half. It never checks that the high half is small enough. The arithmetic wraps around at a fixed number, so an attacker can calculate a high half that fits any lock. One seed then passes for every account. The repair is one line that limits the size of the high half.

## The attack

| Test | What it shows | Result |
|---|---|---|
| `test_attack_takes_over_a_sleeping_account` | An attacker without the seed becomes the owner of a sleeping account and takes all 5 test ETH. | Passed, the attack works |

## Repair: the range check

| Test | What it shows | Result |
|---|---|---|
| `test_same_attack_fails_on_repaired_checker` | The same attack is refused because the proof does not fit. | Passed, the attack fails |
| `test_same_attack_fails_on_repaired_checker_during_a_freeze` | The attack is also refused while the accounts are frozen. | Passed, the attack fails |
| `test_migration_still_works_with_repaired_checker` | The real owner can still move to a new key and use the money. | Passed |
| `testFuzz_false_proof_passes_only_the_broken_checker` | A calculated false proof passes the broken checker and is refused by the repaired one, for 10,000 random pairs of lock and seed. | Passed |
| `testFuzz_no_wrong_input_passes_the_repaired_checker` | No wrong input passed the repaired checker in 10,000 rounds of random values and near misses. | Passed |
| `testFuzz_every_honest_proof_passes_both_checkers` | The right proof passed both checkers for 10,000 random seeds. | Passed |

## The freeze guard alone is not a repair

These tests keep the broken checker.

| Test | What it shows | Result |
|---|---|---|
| `test_same_attack_fails_on_freeze_guard_while_nothing_is_frozen` | The attack is refused when every migration needs a freeze and nothing is frozen. | Passed, the attack fails |
| `test_attack_works_again_during_a_freeze` | The same attack works again as soon as the freeze is on. | Passed, the attack works |
| `test_migration_still_works_with_freeze_guard_during_a_freeze` | The real owner can still migrate during a freeze. | Passed |

## A delay with a veto is a second line

These tests also keep the broken checker.

| Test | What it shows | Result |
|---|---|---|
| `test_same_attack_gets_no_money_before_the_delay_is_over` | The attacker cannot take the money or finish the migration before two days have passed. | Passed, the attack fails |
| `test_veto_by_the_old_key_stops_the_attack` | The old owner key cancels the false migration, and the account stays as it was. | Passed, the attack fails |
| `test_attack_works_after_the_delay_when_nobody_vetoes` | The attacker still gets the account after two days when the owner does not react. | Passed, the attack works |
| `test_migration_still_works_with_delay` | The real owner can still migrate after waiting two days. | Passed |

The third line matters most for sleeping accounts. Their owners are the least likely to see the warning in time.

## We checked the tests too

We removed the range check, the freeze guard, the veto and the waiting time one by one in a temporary copy. We also set the range limit too high once. The matching tests failed all five times.

## What this model does not prove

- **The cause of the exploit.** The model shows that such a mistake would be enough to take over an account. It does not show that this happened on Bittensor.
- **Anything about RISC Zero's code.** The toy check is invented. Advisory GHSA-2hwm-f3w3-mqh4 lists three flaws. The missing size check in our toy is closest to the one in the Groth16 wrapper, and Bittensor's code does not accept Groth16 receipts. The two flaws that matter there are other rules missing from a proof circuit. The model shares only that general idea with them. We did not run or test RISC Zero.
- **A way to attack a real network.** The false proof is arithmetic on our own toy check. It is not a RISC Zero receipt and does not help to make one.
- **How the real migration code behaves.** Bittensor's code is written in Rust and has three migrations of each kind. The model has one of each in Solidity. It leaves out the different key types, including the one that the unguarded calls refuse during a freeze.
- **That the attack would work during a real freeze.** In our model the guarded migrations trust the same broken check. We read the same structure in Bittensor's public code, but we did not run that code.
- **That the toy proof is fit for use.** It shows the seed to everyone, while a real proof keeps it hidden. It is also not tied to the new key, so an observer could copy an honest proof. The repaired checker removes one mistake only.
- **That no wrong input exists.** The fuzz tests tried many values, not all of them. The comment in the repaired checker explains why the sum can no longer wrap around.
- **That a delay is right for Bittensor.** A veto by the old key also lets a thief who has that key block the real owner. We did not test this case.
- **Any losses.** The 5 ETH are test money. The lab contains no real accounts, addresses or amounts.

Do not deploy any of these contracts.
