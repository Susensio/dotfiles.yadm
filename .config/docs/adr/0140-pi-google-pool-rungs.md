# ADR-0140: Put a scored free-tier google rung in every tier's chain instead of leaving the google pool unpriced

Status: Accepted
Date: 2026-11-28

## Context

Every tier's chain answered from three pools: the shared OpenCode Go quota, the claude-bridge five-hour window, and the openai-codex pool that only `top` touched. The google provider (AI Studio, on this account's free tier) sat unused by any chain, although the 2026-11-28 catalog placed its newest generation above models the chains already carried: `gemini-4-hydrogen` at 54.0 on Artificial Analysis Intelligence Index v5.0.2 (Terminal-Bench 4.0 / Terminal-Bench-Science 54/50) against `glm-5.3`'s 32.0, and `gemini-3.8-flash` at 31.0 (20/10) against an unscored free tail.

The alternatives were to keep the chains in the priced pools, to wait for the paid-tier question, or to place the answering models now. The priced pools alone left a 22-point gap at `top`'s fallback that no priced Go model closes, and the same sync had measured that the pool's strongest new heads refuse on this account: every `gpt-6.x` codex model is gated to non-ChatGPT Codex accounts, `claude-fable-5-1` requires usage credits, and the gemini-4 heads carbon/neon/argon answer with a free-tier allowance of zero.

Both placements carry the same unstated property: the free tier's daily allowance is undocumented, so the rung's endurance is unmeasured, and a silently smaller allowance makes the rung fail rather than fall back.

## Decision

`top` places `google/gemini-4-hydrogen` second, behind the claude-bridge lead and ahead of the Go rung, because it is the strongest model the account can actually reach without spending a priced pool. `mid` and `cheap` place `google/gemini-3.8-flash` at the tail ahead of `hy4-flash-free`, on its measured composite against the free tail's absent one.

`mistral/ministral-14b-2512` leaves the reviewer chain and `enabledModels`: the account's Mistral budget answers 402, and no mistral model on the account's tier is reachable, so the provider is out of every chain rather than represented by one dead rung.

The gated heads are recorded in `$bench` with their gates, and the benched codex line records that `gpt-6.2-astra` would displace the placed codex rung if the account gate ever opens.

## Consequences

The tiers now answer from four independent pools, so a provider-wide failure no longer ends the chain while any one pool is alive, and `top`'s fallback loses most of the capability gap the priced pools left.

The cost is one more failure mode per chain: an undocumented free-tier allowance can expire mid-session, and a 429 from it is a gate indistinguishable from the zero-allowance heads until probed — this record is what a later sync reads before re-litigating the placement.

Accepted limitation: the free-tier allowances are undocumented and unmeasured here, so the endurance claim for both rungs is pool independence, not a drain number; the first real lockout replaces the placement with a bench entry.
Accepted limitation: `gemini-4-hydrogen` sits above `glm-5.3` on a composite this harness never exercises directly; the Terminal-Bench columns, not the composite, are the evidence an agentic chain should be ordered on, and they agree.
Accepted limitation: the google pool is free-tier only on this account; a plan change that introduces pricing, or a head that opens on the free tier, re-opens this record.
