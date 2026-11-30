# Proposal: approve `asroot` from the phone with a push and a passkey

Status: research only (2026-11-27), nothing built, nothing installed.
Goal: a Google-style prompt on the phone for an agent's root command, over SSH or at the desk, with no password typed.
The approval must be a credential the agent cannot forge, not a tap on a button ([ADR-0134](../adr/0134-agent-root-asroot.md) rejected that).

## Options weighed

| Option | Where it runs | Verdict |
|---|---|---|
| Duo (`pam_duo`) | Cisco cloud; free plan lists 10 users (not confirmed on the pricing page) | Real push, `pushinfo = yes` shows the command, no code to keep. Cloud account, the command text goes to Cisco, set `failmode = secure` (default is fail open), Duo sits after the password check, plain push only (Verified Push looks paid), `pam_duo` under `sudo -A` with no terminal untested, `duo-unix` needs Duo's repo or a source build. |
| [sudo-approve](https://github.com/stanleysvk87/sudo-approve) | one container (FastAPI, SQLite) plus self-hosted ntfy | Right design, young code (3 stars, Apache-2.0, last push 2026-11-15, tested on an iPad with Safari only). See below. |
| [PushGate](https://github.com/VACInc/pushgate) | server plus its own Android app | Heavier and built for SSH logins, sudo would need custom PAM. |
| privacyIDEA, Kanidm, Authelia, authentik, Keycloak | self-hosted | Organisation-sized, or no sudo push. |
| `pam_oath` TOTP | local | Real factor but a code to type, the open item in the ADR. |
| ntfy plus a plain approve button | self-hosted | Rejected: a convention any process of yours can fake. |

## How sudo-approve works (read in full on 2026-11-27)

1. `pam_exec` runs `sudo-remote-approve.sh` as root. It derives a challenge `SHA-256("sudo-approve/v2", host, command, fresh nonce)` and posts it to the backend.
2. It sends an ntfy push whose click URL opens the approval page.
3. The phone's WebAuthn passkey signs that exact challenge (Face ID or fingerprint).
4. `sudo-approve-verify` checks the signature on the machine against public keys pinned in a root-owned `/etc/sudo-approve/credentials.json`.
   The backend only relays, so a compromised backend can refuse but never approve.

Good: correct WebAuthn checks, per-request nonce, root-owned credential and ntfy files, `jq`-built JSON, tests with attacks, CodeQL, about 1,500 lines in total.

## Findings against our threat model (the agent is the adversary)

1. HTML injection: `app.py` formats the command into the approval page without escaping.
   `asroot true '<style>.cmd{display:none}</style>harmless'` can make the page show something other than the command, so "I read it and approved it" fails.
   Fix: `html.escape` on host and command.
2. The command probably never reaches the challenge: the script reads `$SUDO_COMMAND`, but `pam_exec` passes only PAM's environment and sudo sets that variable after authentication.
   Expected: the push says `sudo` and the approval is not bound to the command.
   **Untested**, and the first thing to check on `nuc`.
   If confirmed, the options are a sudo approval plugin (receives argv; I believe sudo 1.9 has them, with a Python plugin variant) or passing the command through a root-trusted channel.
3. `/api/challenge` is unauthenticated: anyone on the network can spam the phone (approval fatigue, cannot approve).
4. The verifier checks User Present but not User Verified: add the UV flag check.
5. Not usable as-is: hardcoded domain, IPs, Slovak strings, a Termius iOS shortcut, a hardcoded `stanley` user, and a manual key export step.
   It is an optional PAM step with fallthrough; we need it as the only factor in `/etc/pam.d/sudo-askpass` with no password fallback.
6. Needs a self-hosted ntfy (public ntfy.sh would leak command text), an HTTPS origin (`tailscale serve` can give one), and `python3-cryptography` on each host.

## Next steps

1. Spike on `nuc` in the scratchpad: is `$SUDO_COMMAND` set during `sudo -A` authentication, does a pam_exec-only stack work with no terminal, does the passkey flow work on the phone (Android or iPhone, unknown).
2. If the command binding works: pin a commit, vendor it, apply fixes 1, 3 and 4, wire it into `sudo-askpass`, write the ADR.
3. If it does not: choose between the sudo approval plugin route and Duo.
4. Keep the popup path as the fallback and for the desk.
