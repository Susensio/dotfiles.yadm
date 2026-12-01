# Multiple Claude subscriptions in one harness

Status: investigation, no decision recorded
Date: 2026-11-29
Versions: pi 1.6.0, pi-claude-bridge 0.13.0, Claude Code CLI 2.1.322, pi-model-fallback-alias 0.2.1

## Question

A second paid Claude subscription exists and should join this harness without disturbing `pi-model-fallback-alias`, which owns failover across `top`/`mid`/`cheap`.

## What the harness does today

Every Claude model in `model-alias.json` is `claude-bridge/*`, so the subscription in play is whichever Claude Code login sits behind the pi process.

`pi auth check --provider anthropic` returns `credentials_not_configured`, so no request of ours can reach the native Anthropic OAuth path.

Extra usage is off on the account (user-confirmed 2026-11-29).

`model-alias.json` sets no `$defaults`, so a failed rung cools 5 min → 10 → 20 → 40 → 1 h cap, and `settings.json` sets no `retry` block.

## The constraint that decides everything

An account is a Claude Code config directory: `~/.claude`, or `$CLAUDE_CONFIG_DIR` when set. Claude Code owns the credential; pi's `auth.json` never sees it, and one config dir governs one process.

Verified 2026-11-29: `CLAUDE_CONFIG_DIR=/tmp/cc-probe claude auth status` reported `configDirectory: /tmp/cc-probe`, `loggedIn: false`, against a machine whose default login exists.

The bridge must not be handed that variable per request: `src/cc-child.ts` throws when a credential's `env` sets `CLAUDE_CONFIG_DIR`, `HOME` or `USERPROFILE`, because it reads the session files through pi's own values. Process env is allowed.

So `pi-multi-account` and everything shaped like it rotates a different route: numbered OAuth slots stored in `~/.pi/agent/auth.json`, i.e. pi's native `anthropic` provider.

## Extra usage: measured in the code we run, not just warned about

pi warns at startup (`warnings.anthropicExtraUsage`, default true, added 0.66.0: "draws from extra usage and is billed per token"), and softens it in `docs/settings.md` to "may use".

The bridge encodes the three possible outcomes:

- `src/sendable.ts` `assertSendable()` refuses to send a prompt carrying pi's preamble or the phrase pair the gate rejects, because the request "fails with 400 or is billed as extra usage".
- Failure with `out of extra usage` and no rejected plan window gets `THIRD_PARTY_SUSPECT` appended, naming the third-party classification as the likely cause.
- `rate_limit_event` with `overageInUse` and no rejected window warns that the request was billed to Extra Usage; a rejected window served by overage says requests are billed until the reset.

With extra usage off, none of the overage paths can fire: Claude Code can refuse but never bill.

Exhaustion then arrives as a rejected window plus `You're out of extra usage`, which the bridge rewrites through `describeRateLimitFailure()` into `Claude quota exceeded — rate limit (five_hour) — resets …`. That fix is in 0.13.0 (issue #183, closes #58). `quota exceeded` is on pi-ai's non-retryable list, so pi skips its three retries and hands the failure to `pi-model-fallback-alias`, which advances `mid` from `claude-bridge/claude-sonnet-5-5` to `opencode-go/glm-5.3`.

The trap this rules out: with extra usage **on**, Claude Code serves a rejected window from overage and never errors, so the alias chain never fires and the session bills per token instead of falling back. Not applicable here, and the reason to keep it off on both subscriptions.

## The landscape on 2026-11-29

Stars are the useful signal; npm downloads are inflated by mirrors and CI (a 1-star package reported 3.4k/month while a 0-star one reported 283).

| Package / repo | Stars | Route | Verdict |
| --- | --- | --- | --- |
| elidickinson/pi-claude-bridge | 863 (226 forks) | Claude Code | what we run; no account model |
| [PR #60](https://github.com/elidickinson/pi-claude-bridge/pull/60) | — | Claude Code | the only composable design; open, unreviewed |
| earendil-works/pi-claude-code | 459 | Claude Code CLI | second provider id, but refuses proxy/auth overrides |
| hjanuschka/pi-multi-pass | 565 | native OAuth | mature, pools per account, no bridge template |
| router-for-me/CLIProxyAPI | 59.7k | proxy | general gateway |
| musistudio/claude-code-router | 38.4k | proxy | local control plane |
| cortexkit/anthropic-auth | 50 | native OAuth | shaping + auth |
| Sarrius/pi-multi-account | 39 | native OAuth | `setModel` rotator |
| kapybara-org/zerosub | 24 | native OAuth | multi-subscription |
| monotykamary/pi-multiprovider | 9 | native OAuth | account pooling |
| 2solarmax/maxpool | 6 | proxy | bridge-compatible, own account-risk warning |
| Gang-of-Beads/pi-multi-account | 1 | native OAuth | pinned `anthropic-<name>` providers |
| subaud-tools/pi-claude-bridge (`@schuettc`) | 1 | Claude Code | per-session `/claude-account` fork |
| ravshansbox/pi-multi-claude | 1 | native OAuth | — |
| viniciosrab/pi-claude-accounts | 0 | Claude Code | real in-session rotation, token env |
| nvminhtue/pi-multi-accounts | 0 | native OAuth | swaps the single credential |
| sasha-computer/pi-multi-claude-code | repo 404 | native OAuth | gone |

Twelve-plus packages from a dozen authors, published mostly Oct–Nov 2026.

The crowd with traction rotates native OAuth, which is the extra-usage route, and each one ships request shaping to keep its traffic out of that bucket. The route that spends plan quota has only 0–1-star experiments.

## Three shapes, and why only one composes

1. **Account as a session setting.** Accounts are config dirs or env tokens; the provider and model ids never change. The `@schuettc` fork records an account per session (`/claude-account`); `viniciosrab/pi-claude-accounts` sets `CLAUDE_CODE_OAUTH_TOKEN` in `process.env` and switches at 95 % of the 5-hour window, reading utilisation from the bridge's own `anthropic-ratelimit-unified-5h-*` headers. No `setModel`, so no fight — but a chain cannot express "subscription A, then B".
2. **Account as a provider id.** `claude-bridge-work/claude-opus-5-5` via PR #60, or `anthropic-<name>/…` from Gang-of-Beads. Composes exactly like any other rung.
3. **Account as a login slot behind a rotator.** `pi-multi-account`'s numbered slots and pools call `pi.setModel` on failover. The session leaves `alias/mid` for a concrete model and the tier chain is dead for the rest of the session.

Its README states the rule: "does not arbitrate multiple extensions calling `pi.setModel`. Keep one automatic foreground selection owner", plus `neverFailoverProviders` for "unmanaged providers that run their own retry logic", which is what claude-bridge is. It also wants `retry.provider.maxRetries = 0`.

A second conflict, smaller but real: `viniciosrab/pi-claude-accounts` waits on the account that resets first when every account is spent, so the alias chain never gets the error that would drop to `glm-5.3`.

## Options and their actual cost

**Two profiles.** `CLAUDE_CONFIG_DIR=$HOME/.claude-alt claude auth login`, then run pi under that variable. A shell function covers the second window. No new dependency, no `setModel` owner, no rotation; the subscription is chosen when pi starts.

**Port PR #60.** `provider.profiles` registers one provider per config dir, `configDir: null` removes the variable (unset and explicit are different Keychain namespaces), a pinned profile drops inherited `CLAUDE_CODE_OAUTH_TOKEN`/`ANTHROPIC_API_KEY`, and session/resume state is keyed per profile so a foreign CC session is never resumed. Deterministic by design: account selection only, no failover. +643/−53 across 10 files including 367 lines of tests, written against `main` at 0.9.1 while we run 0.13.0, so `src/index.ts` needs a real rebase. Zero reactions and one "+1" comment since 2026-08-10.

**In-session rotation today.** `viniciosrab/pi-claude-accounts`, git install, tokens from `claude setup-token`. The only shipped thing that rotates subscription windows mid-session for the bridge.

**Self-hosted proxy.** Works through the credential `env` (`ANTHROPIC_BASE_URL`), and `maxpool` targets exactly this. Costs: the bridge's gate detection, rate-limit attribution and context probing all assume direct Anthropic; the prompt cache and CC session state are per account; and a subscription may live in the proxy **or** in a config dir, never both, since Anthropic rotates refresh tokens and rejects the previous one — `maxpool` removed importing the CLI login for that reason. Its own README warns that multiplexing is a detectable pattern and that a clawback can hit all pooled accounts at once.

**Omarchy layer.** Plugins are Quickshell bar widgets (`omarchy/plugins.conf` + `omarchy/shell.json`), so none can route model traffic. `akitaonrails.ai-usagebar` is already in the bar and does support named Claude accounts (`ai-usagebar account add`, `[anthropic] accounts_dir`, per-account tabs, and a read-only `ai-usagebar mcp`), i.e. it can show both windows but never choose one. Its guide's own rule applies to any pairing: never run two clients against copies of the same token.

## Findings

- **The second subscription cannot be expressed in `model-alias.json` today.** Account is process env, not a model reference — Open, resolved by option 2 (profile providers) or accepted with two profiles.
- **`pi-multi-account` does not see claude-bridge accounts.** It rotates `auth.json` slots for the native provider — Fixed as a fact; do not revisit without new evidence.
- **Extra usage is real billing where it is available, and a refusal where it is not.** With it off, no route can bill us — Fixed/known.
- **Stacking a `setModel` rotator under the alias extension breaks the chain** for the rest of the session — Fixed as a fact.
- **`viniciosrab/pi-claude-accounts` is the only mid-session rotation that exists**, at 0 stars, and it trades away fallback at full exhaustion — Tracked (option 3).
- **The correct design exists as an unmerged PR against the package we already run** — Tracked (option 2).
- **The Omarchy plugin layer is monitoring only**, and the plugin we need for that is already installed — Fixed.

## Recommendation

Two profiles now as the zero-risk baseline.

Port PR #60 into `patches/` so the second window becomes a rung behind the first, and the alias extension stays the only thing that decides: `top` and `mid` would carry `claude-bridge/…` then `claude-bridge-work/…` before falling to another vendor.

Do not install a `setModel` rotator while `pi-model-fallback-alias` owns selection. Hold `maxpool` until the goal changes from "pi" to "one pool shared across tools and machines".

## Open questions

- Does PR #60 rebase onto 0.13.0 cleanly, and do its two test files still describe the isolation we need?
- Is the directory `ai-usagebar account add` creates a full Claude Code config dir (check `claude auth status` under it), so the bar and a profile could share one login?
- Does extra usage stay off on the second subscription too?
