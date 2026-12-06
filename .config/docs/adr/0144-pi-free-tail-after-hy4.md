# ADR-0144: Place a free tail for pool independence alone, after the free hy4 pool closed

Status: Accepted
Date: 2026-12-06
Supersedes: [ADR-0132](0132-free-pool-evidence.md)

## Context

The 2026-12-05 sync probed the free tails that ADR-0120 placed and ADR-0132 defended, and every one of them had stopped answering.
`opencode-go/hy4-flash-free`, which closed `mid`, `cheap` and the reviewer chain, returned 400 "isn't included in OpenCode Go" while the paid hy4 line still answered, so the model survives in the catalog after leaving the plan.
`beam-free` returned 410 and points at `beam-contributor`, which answers on the endpoint but is absent from pi's catalog, so it cannot be named by an alias.
`hungerg-free` returned 410 and points at `step-5`, a paid model that the drain makes single-prompt-only.
Three chains therefore ended on a rung that could only fail, and the reviewer lost both of its free rungs.

The alternatives were to end the tiers on the free google rung ADR-0140 placed (and start the reviewer at its flash-lite rung), to close the tail with a cheap paid Go model, to wait for `beam-contributor` to reach the catalog, or to place `iceman-contributor-free`.
Ending on the google rung keeps every chain inside reachable pools but gives up the fourth pool that made the tails worth having.
A paid Go tail is worthless by the same arithmetic ADR-0125 recorded: the quota is shared, so a second Go model only helps when the first model's own cap exhausts while the pool still answers, and no leader's cap binds that early.
Waiting leaves the tiers without a tail for an unbounded time.
`iceman-contributor-free` is free, answers here, and has been observed driving a bounded tool loop, but it is unscored, text-only, training-eligible and not zero-retention — the properties ADR-0132 weighed.

ADR-0132 benched it on a comparison that no longer exists: it offered no advantage over the existing free tail, and that tail is the model the plan dropped.

## Decision

`opencode-go/iceman-contributor-free` is the free tail of `mid` and `cheap` and the free rung of the reviewer chain, replacing `hy4-flash-free` and `beam-free`.
It sits last in each tier, after every rung with a score or harness evidence, so it can only answer when the priced pools and the free google rung are already unavailable.
It is placed for pool independence and asserts no capability: no score, no benchmark, no estimate.

ADR-0132 is superseded; its rule that an unscored free model is benched rather than placed gives way to the rule that it may hold the last rung and nowhere else, which the `model-alias.json` comment states.
ADR-0120's tail rule stands; only the model closing the tail changes.

`hy4-flash-free` enters `$bench` because the model is still listed and could return to the plan, while `beam-free` and `hungerg-free` are deprecated and get no tombstone (ADR-0131).
`beam-contributor` is not placed: a target outside the catalog fails its whole chain.

## Consequences

Each tier keeps a fourth independent pool and the reviewer keeps the free rung it answers on first, so a drained Go quota and a spent claude-bridge window still leave a chain.
Every prompt that reaches the last rung is training-eligible and not zero-retention, and the rung accepts no images where the tiers do; the earlier rungs make that a rare path rather than the ordinary one.

Accepted limitation: the free allowance and rate limits of the model are undocumented, so the first lockout arrives as a failed turn rather than a fallback.
Accepted limitation: an unscored model holding the last rung means the tail's capability is unmeasured; the tiers are ordered on the rungs above it, and this record claims nothing about what the tail can do beyond answering.
Accepted limitation: `beam-contributor` is the successor the provider names and cannot be referenced until pi's catalog carries it, so the next sync re-checks the catalog rather than re-deciding this placement.
Accepted limitation: a 402 or 429 from this pool is quota exhaustion, not unavailability (ADR-0131), and the probe that placed it cannot distinguish the two.

