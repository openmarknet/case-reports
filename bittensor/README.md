# Bittensor: the suspected proof exploit

On 30 December 2026, six accounts on Bittensor received the same new key. 229,156.58 TAO, about 38 million dollars, left five of them before the chain stopped at block 9,833,943.

**The cause is suspected, not confirmed.** We think that the proofs were forged through a known flaw in RISC Zero 3.1.0. Bittensor did not ask us for this report. We chose and paid for it ourselves.

The full report shows every step of the attack, the lines of code and the sources: [reports.openmark.net/bittensor/1a05ecf9](https://reports.openmark.net/bittensor/1a05ecf9/)

## What is in this folder

- [REPAIR.md](REPAIR.md) is a proposed order of repair for the Bittensor developers. We have not run or tested it on their code.
- [lab](lab/) is a small teaching model with 14 tests. It shows why a broken proof check is enough to take over an account, and which repairs stop that. It contains no code from Bittensor or RISC Zero and does not help to forge a real proof.

## What is confirmed

| Fact | How we know |
|---|---|
| Six accounts received the same new key | All six carry one key commitment. Five have already used the full key, and it is the same key, byte for byte. No other account on the chain has it. |
| No old key signed for the change | Each key came with an unsigned call that carried a proof of 223,370 bytes. |
| 229,156.58 TAO left five of the accounts | The sum of six transfers in public blocks between 03:07 and 06:10 UTC. |
| No new TAO was created | The number of all TAO grew by 0.359 for each block during the attack and by 0.357 before. |
| 139,903.92 TAO went into the wTAO bridge | The bridge account rose by the same amount, counting the TAO that it staked in that time. |
| The emergency freeze was off | The switch was never set, neither before the first new key nor at the last block. |
| Three of six proof calls do not ask for the freeze | Lines 727, 786 and 830 of the public code. The calls at lines 572, 652 and 695 do ask. |
| All six calls trust the same proof check | They all end in the verifier in risc0.rs. |
| The code has a switch that refuses every proof | It is called DisabledVerifier, in proof.rs from line 363. The runtime chooses the check in line 1708. |
| The public code names RISC Zero 3.1.0 | Cargo.lock, line 15736, read on 30 December 2026. The newer public version 605 names it too. |
| RISC Zero warned about this version on 15 December | The warning is public and rated critical. That was 15 days before the attack. |
| The chain stopped at block 9,833,943 | About 14 minutes after the last key change. |

## What is not known

| Question | What we can say |
|---|---|
| The proofs were forged through the RISC Zero flaw | It is the best explanation we have. We did not check the proofs again, and another mistake is possible. |
| Six different people owned the accounts | One owner with six accounts would look the same. The hurried sale speaks against it. |
| The running chain used exactly the public code | The calls and their behaviour match. We did not rebuild the program that the chain was running. |
| The second way brought the other 1,961 ETH | Times and amounts fit. We did not follow the payments to their end. |
| Who did it | We did not look for a person and name nobody. |

## Sources

- [Bittensor's public code](https://github.com/RaoFoundation/subtensor/tree/fd14bb7a39c970d795826d7a2cef0554768fcd90): The exact version we read
- [The change that added the calls](https://github.com/RaoFoundation/subtensor/pull/3397): Pull request 3397
- [RISC Zero's warning](https://github.com/risc0/risc0/security/advisories/GHSA-2hwm-f3w3-mqh4): GHSA-2hwm-f3w3-mqh4, critical, 15 December 2026
- [Lookonchain on the sale](https://www.lookonchain.com/feeds/88108): What happened to the money on Ethereum
- [Lookonchain on Upbit](https://www.lookonchain.com/feeds/88100): Deposits and withdrawals of TAO stopped
- [The wTAO token](https://etherscan.io/token/0x77e06c9eccf2e797fd462a92b6d7642ef85b0a44): Mints and supply on Ethereum

We leave out the addresses of the six accounts, because their owners are victims. Corrections are welcome at support@openmark.net.
