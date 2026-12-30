# A proposed order of repair for the Bittensor migration calls

Written on 30 December 2026 from public code and public chain data. We read RaoFoundation/subtensor at commit `fd14bb7a39c970d795826d7a2cef0554768fcd90`.

**We have not run, compiled or tested any of this on Bittensor's code.** This is a proposal for the people who know the system. The cause of the exploit is suspected, not confirmed. Step 1 helps whatever the fault in the proof path turns out to be. Step 2 repairs the published RISC Zero flaw, and is not enough if there is another fault.

## The order matters

1. Close all six proof calls before the chain accepts transactions again.
2. Replace the RISC Zero verifier and everything that belongs to it.
3. Deal with the six false keys before normal transfers resume.
4. Limit who can use the calls without a signature.
5. Add a waiting time, an objection and a daily limit.
6. Open the calls again, one kind at a time, and watch them.

Steps 1 and 3 belong in the same restart. Step 2 can take longer, as long as step 1 holds.

## The emergency freeze is not the way to close the calls

`EcFrozen` looks like the emergency stop. For this problem it does not work as one, for four reasons that we read in the code.

- **It opens three more calls.** `migrate_with_proof`, `migrate_with_seed_proof` and `migrate_h160_with_proof` work only during a freeze. They reach the same RISC Zero receipt check as the three commitment calls.
- **It does not close the three commitment calls.** They accept two kinds of new key, P-384 and ML-DSA-65. A freeze refuses only P-384. The six false keys are of the ML-DSA-65 kind. The checks before a transaction enters the pool follow the same rule.
- **It stops the owners and not the false keys.** During a freeze, ordinary keys can no longer move value. Accounts with a revealed ML-DSA-65 key still can.
- **It would probably be refused today.** The code demands that the sudo account is protected by a post-quantum key first. At the last block we found no such protection stored for that account.

A comment above `set_ec_frozen` says that proof-based migrations "remain available in either state". The open commitment calls therefore look like a design choice, not a forgotten line.

## Step 1. Close all six proof calls

**What.** Keep the chain stopped, or restart it with a runtime in which every migration proof is refused. The code already contains `DisabledVerifier`, which refuses every proof. Setting `MigrationProofVerifier` to it in the runtime would close all six calls in one place, both in the pool and in the block.

**Why.** All six calls trust one verifier. Runtime 605 on the main branch does not change that: the pallet, the verifier file and `Cargo.lock` are the same as in 604.

**Look out for the first blocks.** A runtime upgrade needs a block to take effect. Until then the old runtime still accepts proofs, and waiting transactions may still be in the pools. Three options need a decision by the node team:

- Block producers start with empty pools and include only the upgrade.
- The nodes replace the runtime at a chosen block through `codeSubstitutes`. The main network's chain specification already used this once, for another purpose.
- Root turns on safe mode in the first block. Its list of allowed calls does not contain this pallet or balance transfers. It lasts 24 hours and root can extend it by 12 hours at a time. It does not replace the upgrade.

**Cost.** Nobody can migrate with a proof for a while. While ordinary keys still work, owners can bind a new key with a signature through `bind_with_commitment`, `bind_h160_with_commitment` and the two older binding calls.

**Tested or not.** Not tested. We read that `DisabledVerifier` refuses all three kinds of statement, and that calls without a signature pass through the filter used by safe mode. Both need a test on a copy of the chain.

## Step 2. Replace the verifier and everything that belongs to it

**What.** Move to the repaired versions named in advisory GHSA-2hwm-f3w3-mqh4, all together.

| Package | In the code now | Repaired |
|---|---|---|
| risc0-zkvm | 3.1.0, own copy in `vendor/` | 3.2.0 |
| risc0-circuit-rv32im | 4.1.0, own copy in `vendor/` | 4.2.0 |
| risc0-circuit-recursion | 4.1.0 | 4.2.0 |
| risc0-groth16 | 3.0.6 | 3.0.7 |

**Why together.** The advisory describes three separate flaws. Bittensor accepts only succinct receipts, so the Groth16 flaw is not on this path. The flaws in the recursion and rv32im circuits are the relevant ones. The repair changes the control root, a value that the verifier uses to recognise valid circuits.

**The two copies in `vendor/`.** The main `Cargo.toml` replaces two packages with local copies, so an ordinary `cargo update` does not repair them. Both copies must be replaced and Bittensor's own changes applied again, including the extra digest check in `receipt/merkle.rs`. Afterwards `Cargo.lock` should show the repaired version of each package and no second, older one.

**Guest programs and image IDs.** An image ID names the exact guest program. The advisory does not say that these IDs must change, only that receipts must be made again. We still suggest building the four guests again with the new version, because they are built with RISC Zero 3.1.0. If the bytes change, the image IDs change too, and the pins in the runtime, the SDK and `guests.toml` must be updated together. The project's reproducible build is made for this. The three old image IDs marked "legacy" are not used by the six calls we read and could be removed.

**Old receipts.** Receipts made with 3.1.0 or earlier do not pass under 3.2.0. Users who prepared one must make it again with an updated SDK. The stored test receipts must be made again as well.

**Cost.** Work on the two copies, a new weight measurement for the calls, a new SDK release and an independent review.

**Tested or not.** Not tested. Useful tests before release: an old receipt is refused, a new one passes, and a new one for another account, another key or another chain is refused.

## Step 3. Deal with the six false keys

**What.** Replace or remove the false keys before normal transfers resume. Five accounts carry the full false key. The sixth still carries only its commitment, and the holder of the key can activate it later. That is Account 3, and it is the most urgent one: 20,370.59 TAO was still staked there at the last block. The attacker sent it 1 TAO at 05:47 UTC, probably for fees.

**How.** The code already has `governance_recover`. Root can use it to put another post-quantum key on an account, and it clears the old commitment. It cannot return an account to its old ordinary key. That would need a small migration in the runtime upgrade, which must also correct the account's reference count.

**Who gets the account back.** We know of no sign that the old keys leaked. A signature with the old key over the new public key is therefore good evidence of ownership, together with a public notice and some time for objections. We do not know whether six different people own the accounts.

**The moved money.** Replacing a key does not bring money back. The blocks with the thefts were already final when the chain stopped. One collecting address still held 69,161.30 TAO at the last block. What to do about that address is a decision for the network, not a technical repair.

**Also check.** Read every key and commitment that was placed through a proof since the pallet went live, not only these six. We searched for other accounts with this one key. An attacker could have used a second key.

**Cost.** Root power over individual accounts, so each use should be public and explained.

**Tested or not.** Not tested. We read the function and did not run it.

## Step 4. Limit the calls without a signature

**What.** Let the three commitment calls work only during a freeze, like the other three. Put the check in the call and in the pool checks. Before a freeze, an owner has a working key and can sign.

**Why.** A call without a signature lets anyone act on any account, with the proof as the only barrier. The code allows four such migrations per block. At 12 seconds per block that is up to 28,800 per day.

**Not enough alone.** During a freeze the calls are open again. Our lab shows this in a small model: with a broken checker, the attack fails while nothing is frozen and works during a freeze.

**Cost.** Owners who want to prepare early must sign with their old key, which hardware wallets may need to support.

**Tested or not.** The idea is tested in our own model only, not on their code.

## Step 5. A waiting time, an objection and a daily limit

**Waiting time.** A proof that passes should first record a request and send an event. The new key becomes active later, and the old key can object before that. Bittensor already has this idea for coldkey swaps, with an announcement, a dispute and a starting delay of 5 days in the code. The migration calls do not use it. In the five cases with money moved, the first payment left within about four minutes of the new key. The largest part of the first account left after 53 minutes. A waiting time of days would have covered all five.

**Daily limit.** A cap on migrations per day, and on the total balance they cover, limits the damage when both the proof and the warning fail. An attacker can fill the cap to block honest owners, so large accounts may need a separate queue.

**What these do not solve.**

- An owner who is not watching loses the account after the delay. In our lab the attack then still works.
- During a real emergency the old keys may be broken. An objection by an old key then proves little, and a thief could use it to block the owner. A freeze needs another rule, for example a longer delay and a public review.

**Cost.** Honest owners wait. New storage and calls need their own review.

**Tested or not.** The delay and the objection are tested in our own model. The daily limit is not tested at all.

## Step 6. Open again slowly and watch

Open one kind of migration first, with a low limit. Raise an alarm when:

- a migration is made without a signature while no freeze is active,
- the same key or commitment appears on more than one account, as it did six times here,
- an account unstakes or sends most of its balance shortly after a migration,
- an account that never sent a transaction is migrated,
- migrations reach the limit per block or per day,
- a package used by the verifier gets a new advisory.

Each alarm needs a named person and a tested way to close the calls again. The advisory was published on 15 December 2026, about two weeks before the first false key. A switch for root that closes only the migration calls would make the next reaction faster. Safe mode stops much more than that.

**Tested or not.** The repeated key and the quick payments are visible in the chain data of this case. We have not built or run these alarms.

## What we checked and what we did not

- **Read in the code:** the six calls, their pool checks, the verifier, the freeze, `governance_recover`, safe mode's list, the package versions and the replacement of the two packages.
- **Read from the chain:** the freeze value, the six placed keys, the money moved and the stored keys of the sudo account.
- **Run by us:** only our own small model in `lab/`, with 14 tests. It contains none of Bittensor's or RISC Zero's code.
- **Not checked:** the six proofs themselves, the correctness of the guest programs, RISC Zero 3.2.0, the bridge, and any private work by the Bittensor team.
