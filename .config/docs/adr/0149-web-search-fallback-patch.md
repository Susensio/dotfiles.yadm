# ADR-0149: Patch rpiv-web-tools with keyless search fallback instead of replacing it

Status: Accepted
Date: 2026-12-30

## Context

Tavily's monthly free credits ran out and `web_search` failed until the provider was switched by hand.
`rpiv-web-tools` had no fallback, by upstream design.
`pi-web-access` had one but was about ten times the size; the smaller keyless plugins were niche or lacked fallback; self-hosted SearXNG had been blocked by search engines from the same network (homelab ADR-0056).
A fork was awkward because the package lived in a multi-package repository.

## Decision

Patch the installed package through the local patch library.
A failed search tries the providers in the `fallback` list of the plugin's config, each with its own key from a free plan; a failed provider page read uses the plugin's plain fetch; an explicit per-call provider stays strict.
Keyless endpoints were tried and dropped in favour of keyed providers, which kept the handwritten part small.
A second patch moved Firecrawl search to the v2 API, v1 having been removed.

## Consequences

Search survives one spent quota with no manual switch, and the answer names the backends that failed.
Without a `fallback` list there is no fallback; the config holds the keys and is untracked, so a new machine needs both set up again.
When every configured provider fails, search fails.
Both patches are ours to keep until upstream ships the equivalent.
