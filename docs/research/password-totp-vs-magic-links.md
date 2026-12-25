# Research: Password + TOTP vs. Passwordless Magic Links for Nami v1

**Date:** 2026-12-19
**Status:** Decided — adopted in [ADR-0004](../adr/0004-padlock-password-and-totp-authentication.md) (superseding the deleted `ADR-0002`)
**Scope:** Evaluating replacing Nami's previously planned passwordless `Padlock::MagicLink` + sudo-only `Padlock::Password` design (`ADR-0002`, now superseded by [ADR-0004](../adr/0004-padlock-password-and-totp-authentication.md)) with **Password + Authenticator App OTP (TOTP)** for v1, inspired by [Pi-hole v6](https://pi-hole.net/).

---

## Executive Summary

Replacing email magic links with **Password + TOTP** for Nami v1 is a **net security and operational upgrade** for a self-hosted, ≤10-user financial platform—**provided** five specific pitfalls are engineered out from day one:

1. **Eliminates the email single-point-of-failure and SMTP bootstrap fragility.** Email magic links are single-factor authentication delegated to the user's email inbox (explicitly prohibited as an out-of-band authenticator by [NIST SP 800-63B-4](https://pages.nist.gov/800-63-4/sp800-63b.html)) and couple routine sign-in to the `DungeonMaster`'s personal Gmail SMTP setup ([`docs/general-vision-and-scope.md`](../general-vision-and-scope.md)). Password + TOTP decouples authentication from email completely.
2. **Raises routine sign-in from AAL1 to AAL2 (two-factor), but is NOT phishing-resistant.** Password + TOTP satisfies NIST AAL2's two-factor possession + knowledge requirement, while still being vulnerable to real-time Adversary-in-the-Middle (AiTM) proxy phishing. Planning Passkeys (`Padlock::Passkey`) as an additive v2 factor closes this gap cleanly.
3. **Introduces reversible secret storage and strict verifier state requirements.** TOTP shared secrets cannot be hashed; they must be encrypted at rest (non-deterministic AES-256-GCM via Rails `ActiveRecord::Encryption`), protected from replay within the time-step window ([RFC 6238 §5.2](https://datatracker.ietf.org/doc/html/rfc6238#section-5.2)), and guarded with per-account + per-IP rate limiting ([RFC 4226 §7.3](https://datatracker.ietf.org/doc/html/rfc4226#section-7.3)).
4. **Account recovery must NOT silently reintroduce the email security floor.** Self-service "reset password / disable 2FA via email" collapses Password + TOTP back to email-inbox security. Nami should instead rely on **hashed single-use recovery codes** plus **`DungeonMaster` server-side CLI/rake recovery** (matching Pi-hole v6's operational model).
5. **Switching cost right now is minimal.** Only `Character`, `Session`, and `Padlock::Username` exist in [`db/schema.rb`](../../db/schema.rb) today; neither `Padlock::MagicLink` nor `Padlock::Password` has been implemented yet.

---

## 1. Pi-hole v6's Authentication & 2FA Model (The Inspiration)

### How Pi-hole v6 Implements Authentication

Released on February 18, 2025, [Pi-hole v6](https://pi-hole.net/) replaced its legacy PHP/lighttpd web stack with an embedded webserver and REST API inside `pihole-FTL` ([`pi-hole/FTL`](https://github.com/pi-hole/FTL)), consolidating settings into `/etc/pihole/pihole.toml` ([Pi-hole Docs](https://docs.pi-hole.net/)). Its authentication model consists of four interlocking mechanisms:

- **Password + Optional TOTP 2FA:** Clients authenticate via `POST /api/auth` to obtain a session ID (`sid`) validated by `check_client_auth()` in `src/api/auth.c`. The web/API password hash is stored in `webserver.api.pwhash`, and enabling 2FA stores a Base32-encoded shared secret in `webserver.api.totp_secret` (standard 6-digit, 30-second, HMAC-SHA-1 TOTP compatible with Google Authenticator, Authy, Ente Auth, etc.). When enabled, both web UI logins and standard API sessions require the password plus a valid TOTP token ([Pi-hole Docs](https://docs.pi-hole.net/)).
- **App Passwords (`webserver.api.app_pwhash`):** Because automation scripts and integrations (e.g., Home Assistant) cannot solve interactive TOTP challenges, Pi-hole v6 allows generating a one-time-displayed, high-entropy App Password stored as a hash (`webserver.api.app_pwhash`). App-password sessions bypass TOTP, and by default run with restricted privileges (`webserver.api.app_sudo = false`), blocking core server configuration changes unless explicitly permitted ([Pi-hole Docs](https://docs.pi-hole.net/); [`pi-hole/FTL`](https://github.com/pi-hole/FTL)).
- **Server-Side CLI Recovery (Zero Email Dependency):** Pi-hole assumes no outbound mail server exists. All recovery runs via local/SSH/Docker shell access:
  - `sudo pihole setpassword` resets (or clears) the password (or `FTLCONF_webserver_api_password` in Docker).
  - `sudo pihole-FTL --totp` computes and prints a live valid 6-digit TOTP code directly from the server's secret.
  - `sudo pihole-FTL --config webserver.api.totp_secret ""` disables 2FA if the operator is locked out.
- **Hard-Won Security Lessons from Pi-hole v6 Disclosures:** Security advisories against [`pi-hole/FTL`](https://github.com/pi-hole/FTL) revealed exact implementation hazards relevant to any self-hosted Password + TOTP system:
  1. **Secret leakage in diagnostics and backups:** Storing `totp_secret`, `pwhash`, and `app_pwhash` in plaintext config required explicit redaction from debug logs (`pihole -d` / tricorder), `GET /api/config`, and Teleporter backup exports (`GET /api/teleporter`).
  2. **Privilege boundaries on non-interactive API sessions:** Restricted App-Password or CLI sessions must be strictly prevented from reading or revoking interactive human sessions (e.g., `/api/auth/sessions`) or reading credential material.

### Why Pi-hole's Model Fits—and Where Nami's Threat Model Diverges

Nami already shares an important structural analogy with Pi-hole v6: **Nami's `Familiar` + `Padlock::Token` (isolated to `ApiController`) directly corresponds to Pi-hole's App Password model**—non-human API clients never touch TOTP or interactive Web UI sessions. However, Nami's threat model is materially stricter than Pi-hole's:

| Dimension | Pi-hole v6 | Nami | Implication for Nami |
|---|---|---|---|
| **User model** | Single shared admin credential | Multi-user (≤10): 1 `DungeonMaster`, multiple `Adventurer`s, multiple `Familiar`s | Must handle per-`Character` credentials, onboarding/invitations, user enumeration, and non-admin recovery without giving `Adventurer`s shell access |
| **Network exposure** | Primarily LAN / VPN appliance | Self-hosted via Kamal + Thruster; often Internet-exposed over HTTPS | Must withstand Internet-scale credential stuffing, brute-force, and automated scanning on `/session` |
| **Data sensitivity** | DNS query logs & ad-blocking config | Personal & small-business financial ledgers, budgets, attached financial documents | Higher target value; compromise of credentials or backups exposes sensitive financial records |
| **Secret storage** | Plaintext `totp_secret` in `/etc/pihole/pihole.toml` | SQLite database (`storage/`) | TOTP secrets MUST be authenticated-encrypted at rest (not plaintext in SQLite), and backups must be separated from `RAILS_MASTER_KEY` |
| **Email infrastructure** | None | Optional/planned personal Gmail SMTP for notifications & summaries | Authentication should NOT depend on Gmail SMTP availability, even if notifications use it |

---

## 2. Standards & Security Posture Comparison

### NIST SP 800-63B-4 Classification

[NIST SP 800-63B-4](https://pages.nist.gov/800-63-4/sp800-63b.html) (*Digital Identity Guidelines: Authentication and Authenticator Management*, finalized July/August 2025) defines three Authenticator Assurance Levels (AAL1–AAL3) and normative rules for each authenticator class:

| Mechanism | NIST SP 800-63B-4 Classification | Assurance Ceiling | Key Normative Findings |
|---|---|---|---|
| **Email Magic Link alone** (Nami's planned routine login) | **Not an approved OOB authenticator** (§3.1.3) | Effectively **≤ AAL1** (delegated to email provider) | NIST SP 800-63B explicitly states: *"Methods that do not prove possession of a specific device, such as voice-over-IP (VOIP) or **email, SHALL NOT be used for out-of-band authentication**."* Email is susceptible to password-only access, transit/MTA interception, and DNS/MX rerouting. |
| **Password alone** | **Password** (formerly *Memorized Secret*, §3.1.1 / §3.2.2) | **AAL1** | Single-factor ("something you know"). Requires breach-blocklist checking, no arbitrary periodic rotation, password-manager paste/autofill support, and rate limiting. |
| **Password + Authenticator App TOTP** | **Password (§3.1.1) + Single-Factor OTP Device (§3.1.4)** (or **Multi-Factor OTP Device §3.1.5** when phone is PIN/biometric-locked) | **AAL2** (non-phishing-resistant) | Proves possession and control of two distinct factors (knowledge + possession). Explicitly classified by NIST as **not phishing-resistant** because OTPs lack cryptographic verifier-name/channel binding (§3.2.5). |
| **Passkeys / WebAuthn** (Nami's planned future addition) | **Multi-Factor Cryptographic Authenticator** (§3.1.8 / §3.2.5) | **Phishing-resistant AAL2 / AAL3** | NIST SP 800-63B-4 mandates that AAL2 verifiers **SHALL offer at least one phishing-resistant authentication option**. Adding `Padlock::Passkey` in v2 makes Nami fully aligned with SP 800-63B-4. |

> **Key takeaway on Nami's current ADR-0002 posture:** In `ADR-0002`, routine sign-in relies solely on an email magic link, while `Padlock::Password` is only prompted for sudo actions. That means a compromise of an `Adventurer`'s email inbox immediately grants **full read/write access to all financial ledgers, budgets, and attached financial documents** without ever needing the sudo password. Switching routine sign-in to **Password + TOTP** puts two independent factors in front of *all* financial data.

### RFC 6238 (TOTP) & RFC 4226 (HOTP) Cryptographic Mechanics & Mandatory Verifier Rules

TOTP ([RFC 6238](https://datatracker.ietf.org/doc/html/rfc6238)) builds directly on HOTP ([RFC 4226](https://datatracker.ietf.org/doc/html/rfc4226)) by replacing the incrementing event counter $C$ with a time-step counter $T$:

$$T = \left\lfloor \frac{\text{Current Unix Time} - T_0}{X} \right\rfloor, \quad \text{TOTP} = \text{Truncate}\big(\text{HMAC-H}(K, T)\big) \bmod 10^d$$

Primary-source requirements that Nami's verifier **must** enforce:

1. **Shared secret entropy ([RFC 4226 §4 R6](https://datatracker.ietf.org/doc/html/rfc4226#section-4)):** Shared secret $K$ MUST be at least **128 bits** (16 bytes); **160 bits** (20 bytes, 32 Base32 characters) is **RECOMMENDED** (matching SHA-1's block/output size). Generate exclusively with a CSPRNG (`SecureRandom.random_bytes(20)`).
2. **Hash algorithm, digits, and time step ([RFC 6238 §4 & §5.1](https://datatracker.ietf.org/doc/html/rfc6238#section-4), [Google Key URI Format](https://github.com/google/google-authenticator/wiki/Key-Uri-Format)):**
   - RFC 6238 defaults to **HMAC-SHA-1** ($T_0 = 0$, $X = 30\text{s}$, $d = 6$ digits) and permits HMAC-SHA-256 / HMAC-SHA-512.
   - **Interoperability warning:** Despite SHA-256/SHA-512 being allowed by RFC 6238, multiple mainstream authenticator apps (historically Google Authenticator and older clients) ignore the `algorithm` and `digits` parameters in `otpauth://` URIs and hardcode **SHA-1, 6 digits, 30 seconds** ([Key URI Format](https://github.com/google/google-authenticator/wiki/Key-Uri-Format)). Note that HMAC-SHA-1 does **not** suffer from SHA-1's collision attacks; its PRF/MAC security remains intact for 6-digit OTP truncation. **Use HMAC-SHA-1, 6 digits, 30-second step for v1 compatibility.**
3. **Dynamic truncation ([RFC 4226 §5.3](https://datatracker.ietf.org/doc/html/rfc4226#section-5.3)):** Take the low-order 4 bits of the last HMAC byte as offset $o$, extract 4 bytes starting at $o$, mask the most significant bit (`& 0x7fffffff`) to avoid signedness ambiguity, and compute modulo $10^6$ (zero-padded to 6 characters).
4. **Clock drift tolerance ([RFC 6238 §5.2](https://datatracker.ietf.org/doc/html/rfc6238#section-5.2)):** Verify against a tight window of $\pm 1$ time step (previous, current, next — 90 seconds total) rather than wide windows that linearly increase brute-force success probability.
5. **Mandatory single-use replay prevention ([RFC 6238 §5.2](https://datatracker.ietf.org/doc/html/rfc6238#section-5.2)):**
   > *"Note that a prover may send the same OTP inside a given time-step window multiple times to a verifier. **The verifier MUST NOT accept the second attempt of the OTP** after the successful validation has been issued for the first OTP, which ensures one-time only use of an OTP."*
   Store `last_used_timestep` (or `last_otp_at` floored to the 30s step) on the TOTP credential record and reject any matched step $T \le \text{last\_used\_timestep}$.
6. **Server-side throttling ([RFC 4226 §7.3](https://datatracker.ietf.org/doc/html/rfc4226#section-7.3)):** Because 6-digit truncation has only $10^6$ possible values (less than 20 bits of entropy — far below NIST SP 800-63B's 64-bit threshold), strict verifier rate-limiting is **mandatory**.

### OWASP Cheat Sheets Alignment

- **[OWASP Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html):** Generic login error messages, constant-time/timing-equalized authentication paths to prevent user enumeration, per-account and per-IP brute-force throttling, session ID regeneration on authentication.
- **[OWASP Multifactor Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Multifactor_Authentication_Cheat_Sheet.html):** Verify TOTP enrollment by requiring a valid live code before activating 2FA; issue CSPRNG single-use recovery codes stored hashed at rest; invalidate recovery codes immediately upon use; enforce strict identity verification for MFA resets.
- **[OWASP Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html):** For `bcrypt`, use cost factor $\ge 10$ (Rails' default `BCrypt::Engine::DEFAULT_COST` is 12) and explicitly handle bcrypt's **72-byte truncation limit** (Rails `has_secure_password` enforces `length <= 72` bytes automatically). Argon2id is OWASP's top choice for greenfield apps without dependency constraints, while `bcrypt` remains acceptable and is already bundled in Nami's [`Gemfile`](../../Gemfile).
- **[OWASP Forgot Password Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html):** Treat account recovery as an equivalent authentication boundary—revoke existing sessions on reset, send high-risk notifications, and avoid leaking account existence.

---

## 3. Security Risks Introduced or Changed by Password + TOTP

Switching to Password + TOTP does not eliminate all risk—it **shifts** the attack surface onto six concrete areas that Nami must handle deliberately:

### 3.1 Reversible TOTP Secret Storage at Rest
- **The risk:** Unlike passwords (one-way hashed with `bcrypt`) or `Padlock::Token` (SHA-256 hashed), the server **must** recover the plaintext shared secret $K$ to compute `HMAC-SHA-1(K, T)` on every login. Anyone who obtains a plaintext SQLite file or backup gets every user's TOTP seed permanently.
- **Mitigation in Rails 8.1:**
  - Use **non-deterministic** `ActiveRecord::Encryption` (`encrypts :secret` — **never** `deterministic: true`, since TOTP secrets are looked up via `holder_id`, not by secret value). Rails' default `ActiveRecord::Encryption::Cipher::Aes256Gcm` provides authenticated encryption (AES-256-GCM) with random IVs per record ([Rails Guides: Active Record Encryption](https://guides.rubyonrails.org/active_record_encryption.html); [API Docs](https://api.rubyonrails.org/classes/ActiveRecord/Encryption/Cipher/Aes256Gcm.html)). Nami already uses `ActiveRecord::Encryption` in [`Padlock::Username`](../../app/models/padlock/username.rb).
  - **Key blast radius & SQLite backups:** Because `ActiveRecord::Encryption` keys live in `config/credentials.yml.enc` unlocked by `RAILS_MASTER_KEY`, **never store `RAILS_MASTER_KEY` alongside SQLite database backups** (e.g., in the same S3 bucket or tarball). If an attacker gets both the SQLite file and `RAILS_MASTER_KEY`, every TOTP secret is compromised simultaneously.
  - **Log & console hygiene:** [`config/initializers/filter_parameter_logging.rb`](../../config/initializers/filter_parameter_logging.rb) already filters `:secret`, `:otp`, and `:passw`, and [`config/environments/production.rb`](../../config/environments/production.rb) sets `config.active_record.attributes_for_inspect = [ :id ]`. Additionally ensure `recovery_code` / `totp_code` params are filtered and that future Nami data-export/backup features exclude `padlock_*` tables (a direct lesson from Pi-hole's Teleporter disclosure).

### 3.2 Non-Phishing-Resistant Authentication (AiTM Proxy Phishing)
- **The risk:** If Nami is exposed to the Internet, an attacker operating a real-time reverse proxy (Adversary-in-the-Middle) on a lookalike domain can relay the user's username, password, and live 6-digit TOTP code to Nami in real time and capture the resulting `cookies.signed[:session_id]`. Neither passwords nor TOTP bind to the TLS origin ([NIST SP 800-63B-4 §3.2.5](https://pages.nist.gov/800-63-4/sp800-63b.html)).
- **Mitigation:**
  - Acceptable residual risk for v1 of a private ≤10-user self-hosted instance (low mass-phishing profile, especially if paired with a password manager that checks the exact domain before autofilling).
  - Keep `Padlock::*` cleanly extensible so **Passkeys (`Padlock::Passkey` via WebAuthn)** can be added in v2 for genuine origin-bound phishing resistance.
  - Enforce HTTPS in production using the Rails omakase pattern: uncomment `config.force_ssl = true` (and `config.assume_ssl = true` behind Kamal's SSL-terminating proxy, or `config.ssl_options` excluding `/up` if Rails handles redirects) in [`config/environments/production.rb`](../../config/environments/production.rb). Per Rails 8 defaults, [`app/controllers/concerns/authentication.rb`](../../app/controllers/concerns/authentication.rb) intentionally omits `secure:` and relies on `ActionDispatch::SSL` (`config.force_ssl = true`) to flag `session_id` cookies as `Secure` alongside `HttpOnly` and `SameSite=Lax`—remember that `ActionDispatch::Cookies` defaults `secure:` to `false` while `force_ssl` remains commented out.

### 3.3 TOTP Replay Within the Validity Window
- **The risk:** With a 30-second step and $\pm 1$ drift tolerance, a valid 6-digit code remains mathematically valid for up to **90 seconds**. Without server-side tracking, an eavesdropper or shoulder-surfer can reuse the exact code during that window, violating [RFC 6238 §5.2](https://datatracker.ietf.org/doc/html/rfc6238#section-5.2).
- **Mitigation:** Persist `last_used_timestep` (integer) on `Padlock::Totp`. Inside an ActiveRecord transaction (`with_lock` / SQLite `BEGIN IMMEDIATE`), find the matching timestep $T \in \{T_{\text{now}}-1, T_{\text{now}}, T_{\text{now}}+1\}$; reject if `last_used_timestep.present? && T <= last_used_timestep`; otherwise atomically update `last_used_timestep = T`. Because Nami runs on a single SQLite database with serialized writes, atomic replay enforcement is trivial and race-free.

### 3.4 Online Brute-Force, Credential Stuffing, Timing Attacks & User Enumeration
- **The risk:** Under `ADR-0002`, `Padlock::Password` was never exposed to unauthenticated Internet traffic. Moving Password + TOTP to `/session` exposes both factors to public login probes:
  - **Credential stuffing:** Reused passwords from third-party breaches become testable on the public login endpoint.
  - **6-digit TOTP brute force:** With $\pm 1$ drift (3 valid codes out of $10^6$), an unthrottled attacker who already knows a password has a $\approx 3 \times 10^{-6}$ chance per guess (e.g., 10,000 guesses across rotated IPs yields ~3% odds per 30s window, compounding rapidly).
  - **Timing & two-step enumeration:** Checking `Padlock::Username.find_by` and skipping `bcrypt` when nil creates a ~150–300ms latency side channel that enumerates valid emails. Likewise, a two-step login UI (Step 1: email+password → Step 2: TOTP) leaks whether a password was correct when Step 2 appears, unless TOTP is prompted unconditionally or entered on the same form.
- **Mitigations in Rails 8.1:**
  - **Single-screen or opaque flow:** Either collect Username + Password + TOTP on one form (like Pi-hole v6's login form—zero oracle for whether password alone was right!) OR, if using a two-step flow (Step 1: email+password → Step 2: TOTP), never reveal whether the email exists, and strongly rate-limit both steps. Note: a **single form** (Username + Password + TOTP, or Password + TOTP once TOTP is mandatory) completely eliminates the Step-1 password-validity oracle! If TOTP is optional for some `Adventurer`s, two-step is cleaner UX but requires careful handling (e.g., short-lived signed pending-challenge cookie + strict per-account rate limiting).
  - **Constant-time verification:** Always run a dummy `BCrypt::Password.create` / Rails [`authenticate_by`](https://api.rubyonrails.org/classes/ActiveRecord/Core/ClassMethods.html) work factor when the username is not found, and compare candidate TOTP codes using [`ActiveSupport::SecurityUtils.fixed_length_secure_compare`](https://api.rubyonrails.org/classes/ActiveSupport/SecurityUtils.html#method-c-fixed_length_secure_compare) across all steps in the drift window without short-circuiting.
  - **Dual rate limiting (`ActionController::RateLimiting` + `solid_cache`):** [`SessionsController`](../../app/controllers/sessions_controller.rb) currently only throttles by IP (`rate_limit to: 10, within: 3.minutes, only: :create`). Add a **second** `rate_limit` keyed by normalized username / `character_id` (e.g., `by: -> { params[:username].to_s.strip.downcase }`, e.g., 5 attempts per 3 minutes or 10 per 15 minutes) so distributed botnets rotating IPs cannot brute-force a single `Character`'s password or 6-digit TOTP ([Rails API: `ActionController::RateLimiting`](https://api.rubyonrails.org/classes/ActionController/RateLimiting/ClassMethods.html)). For a ≤10-user app, also consider a tight global unauthenticated login ceiling.
  - **Password quality:** Enforce minimum length (e.g., $\ge 12$–$15$ characters, max 72 bytes for bcrypt) per [NIST SP 800-63B-4 §3.2.2](https://pages.nist.gov/800-63-4/sp800-63b.html) without arbitrary character-class rules or periodic expiration, and allow password-manager autofill (`autocomplete="username"`, `autocomplete="current-password"`, `autocomplete="one-time-code"`).

### 3.5 Clock Skew / NTP Drift on Self-Hosted Hardware
- **The risk:** TOTP relies on synchronized Unix UTC time on both the Nami container host and the user's phone. Single-board computers without a battery-backed RTC (e.g., Raspberry Pi after a power outage before NTP sync) or paused/resumed local VMs can drift more than 30–60 seconds, breaking all TOTP logins.
- **Mitigation:**
  - Verify against $\pm 1$ time step ($\pm 30\text{s}$ drift tolerance).
  - Document NTP (`systemd-timesyncd` / `chrony`) as a host prerequisite in deployment docs; optionally surface server UTC time on the admin diagnostics page so clock skew is immediately obvious.
  - Recovery codes and `DungeonMaster` CLI bypass remain unaffected by clock skew.

### 3.6 The Account Recovery & Lockout Trap (Critical Design Pitfall)
- **The risk:** When a user loses their phone (TOTP secret gone) or forgets their password, they are locked out. **The #1 architectural trap** is adding a familiar "Forgot password / Reset 2FA via email link" feature:
  - If an email link can reset a password **and** disable/reset TOTP, then an attacker who compromises the user's email inbox regains full account takeover—**collapsing the entire Password + TOTP security model straight back down to the magic-link email floor**, while still keeping all the complexity of passwords and TOTP!
  - Even if email can only reset the password (requiring TOTP to complete), it still reintroduces the SMTP dependency for recovery.
- **Safe Recovery Design for Nami (≤10 users, self-hosted):**
  1. **Single-use Recovery Codes (`Padlock::RecoveryCode`)** — for lost authenticator app:
     - Generated at TOTP enrollment (e.g., **8–10 codes**, each $\ge 64$–$80$ bits of CSPRNG entropy, e.g. `SecureRandom.hex(5)` formatted as `xxxx-xxxx-xx` or 10 bytes = 80 bits, displayed **once** with a mandatory "I have saved these codes" confirmation).
     - Stored **one-way hashed** (e.g., `bcrypt` or `SHA-256` with a server pepper/HMAC; with $\ge 80$ bits of random entropy, `OpenSSL::HMAC.hexdigest("SHA256", key, code)` is fast and offline-bruteforce-proof, or `bcrypt` works identically to passwords).
     - Using a recovery code **still requires the user's password**, immediately invalidates that recovery code (single-use), revokes other sessions or sends an alert, and prompts TOTP re-enrollment ([OWASP MFA Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Multifactor_Authentication_Cheat_Sheet.html)).
  2. **Out-of-band `DungeonMaster` recovery for `Adventurer`s** — for forgotten password or lost phone + lost recovery codes:
     - Because Nami has at most 10 humans (family, household, or small business team) who know the `DungeonMaster` in real life, the `DungeonMaster` (after sudo confirmation and out-of-band human verification) can issue a **single-use, short-lived reset/recovery link** (copied and handed over via Signal/in-person, or optionally emailed) that forces setting a new password + re-enrolling TOTP and immediately revokes all active `Session`s for that `Adventurer`.
  3. **Server-side CLI/Rake recovery for the `DungeonMaster`** (Pi-hole v6 pattern):
     - If the `DungeonMaster` loses both authenticator and recovery codes (or forgets their password), shell access to the host/container provides recovery via rake tasks (e.g., `bin/rails padlock:dm:reset_password`, `bin/rails padlock:dm:reset_totp` or `bin/rails padlock:dm:generate_totp` analogous to `pihole setpassword` and `pihole-FTL --totp`), which revoke existing `DungeonMaster` sessions and log an audit event.

---

## 4. Security & Operational Risks Eliminated by Dropping Magic Links

Dropping `Padlock::MagicLink` removes four serious classes of risk that are disproportionately painful in a self-hosted Rails app:

1. **Email Inbox Compromise = Full Account Takeover:** Under magic links, Nami's authentication strength is strictly capped by each `Adventurer`'s email provider hygiene. If an `Adventurer` reuses their email password or lacks 2FA on Gmail/Outlook, their Nami financial ledgers are protected by a single weak factor.
2. **SMTP Dependency & Bootstrap Chicken-and-Egg Failure:** [`docs/general-vision-and-scope.md`](../general-vision-and-scope.md) specifies using the `DungeonMaster`'s personal Gmail for outbound email. Gmail App Passwords can be revoked when the Google password changes, Google OAuth refresh tokens expire or require re-consent, and SMTP delivery can stall or land in Spam. Under magic links, **any Gmail hiccup locks every human out of Nami**, which previously forced maintaining a special password-authenticated rake task just to mint a no-SMTP magic link (`ADR-0002`). With Password + TOTP, **email becomes strictly optional and non-critical** (notifications, summaries, alerts)—Nami boots and authenticates cleanly on day 1 with zero SMTP configured.
3. **Email Scanner Prefetching Burning Single-Use Tokens:** Enterprise and consumer mail gateways (Microsoft Defender Safe Links, Proofpoint, Mimecast, antivirus plugins) routinely follow URLs in incoming emails via HTTP `GET` to inspect for phishing. A naive `GET /magic_links/:token` sign-in endpoint gets silently consumed before the user clicks, forcing a clunky two-step "Click button to confirm sign-in" interstitial page to work around prefetchers.
4. **Email Transit, Archiving, and URL Token Leakage:** Magic-link tokens traverse SMTP hops (where STARTTLS is opportunistic unless MTA-STS is enforced), sit indefinitely in Sent/Inbox/Trash folders and IMAP caches, and appear in URLs—exposing them to browser history, reverse-proxy/web server access logs, and `Referer` headers unless carefully stripped ([OWASP Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html)).

---

## 5. Nami-Specific Architectural & Product Tradeoffs (v1 Evaluation)

### 5.1 Impact on Existing ADRs, Glossary, and Codebase

Nami is currently at an ideal inflection point—only `characters`, `padlock_usernames`, and `sessions` exist in [`db/schema.rb`](../../db/schema.rb). None of `Padlock::Password`, `Padlock::MagicLink`, `Padlock::Invitation`, or `Padlock::Token` have migrations or models yet. Making this change now requires **zero data migrations or throwaway code**, only updating:

- **`docs/adr/0002-padlock-passwordless-auth-and-sudo-password.md`** (superseded by [ADR-0004](../adr/0004-padlock-password-and-totp-authentication.md)): Replace `Padlock::MagicLink` with `Padlock::Totp` and `Padlock::RecoveryCode`; update `Padlock::Password`'s role from sudo-only to primary login factor + sudo factor; drop the no-SMTP magic-link rake workaround in favor of `DungeonMaster` password/TOTP recovery rake tasks.
- **[`GLOSSARY.md`](../../GLOSSARY.md)**: Update the **Password** definition (currently *"strictly for confirming high-risk actions and server-side Dungeon Master recovery, never for routine sign-in"*) and add **Authenticator** / **TOTP** and **Recovery Code** under **Padlocks** if desired.
- **[`docs/general-vision-and-scope.md`](../general-vision-and-scope.md)**: Update the Authentication bullets and remove the note requiring a rake magic-link task when Gmail SMTP is unconfigured.
- **Note on foreign key naming:** [`app/models/padlock/username.rb`](../../app/models/padlock/username.rb) uses `holder_id` (not `character_id` as written in `ADR-0002`); new `Padlock::Password`, `Padlock::Totp`, and `Padlock::RecoveryCode` models should follow `holder_id` consistently.

### 5.2 Sudo Confirmation When Password Is Used for Sign-In

In `ADR-0002`, `Padlock::Password` served as a separate factor for high-risk actions (changing `Padlock::Username`, deleting `Character`s, inviting `Adventurer`s, mass session/token revocation, managing `Familiar`s). If Password is now used at sign-in, what confirms sudo actions?

- **Option A — Re-enter Password + Fresh TOTP (or TOTP-only step-up) with a short sudo window (Recommended):**
  - Prompting for **Password + current TOTP** (or a **fresh TOTP code** if re-verifying within an active session) protects against both an **unattended unlocked browser** (local physical access) and a **stolen session cookie** (XSS / device theft)—an attacker with only a stolen `session_id` cookie has neither the password nor the live 30-second TOTP generator.
  - Note RFC 6238 §5.2 replay interaction: if a user logs in and immediately triggers a sudo action within the same 30-second step, they would have to wait up to 30 seconds for the next TOTP code *unless* login grants a brief initial sudo grace window (e.g., 5–10 minutes via `sudo_authenticated_at` on `Session`, matching GitHub's sudo mode) for non-credential actions, while credential-mutating actions (changing password/TOTP/username) always require Password (and/or fresh TOTP).
- **Option B — Password-only sudo confirmation:**
  - Still protects against unattended browsers and stolen session cookies, avoids the 30-second TOTP wait right after login, and stays simple—though weaker than Password + TOTP if an attacker obtained the password via phishing/keylogging.
- **Recommendation:** Require **Password** for general sudo actions (with a 10-minute session sudo window or per-action prompt) and **Password + fresh TOTP** specifically for credential-modifying actions (changing `Padlock::Username`, disabling/rotating `Padlock::Totp`, regenerating `Padlock::RecoveryCode`s).

### 5.3 Onboarding & `Padlock::Invitation` Without Magic Links

Dropping magic links does **not** break `Padlock::Invitation`; in fact, it makes onboarding work with **zero SMTP configured**:

1. **First-run `DungeonMaster` bootstrap:** A one-time rake task (`bin/rails padlock:dm:bootstrap`, refusing to run once a `Character::DungeonMaster` exists) creates the `DungeonMaster` + `Padlock::Username` and either:
   - prompts interactively for the initial password + prints a Base32 secret/QR (or one-time setup URL) to finish TOTP enrollment in the browser, **or**
   - prints a single-use, short-lived `Padlock::Invitation` URL to stdout so the `DungeonMaster` completes password + TOTP + recovery-code setup in the browser UI (same unified onboarding flow as `Adventurer`s!).
2. **`Adventurer` invitation (`Padlock::Invitation`):**
   - `DungeonMaster` creates a `Padlock::Invitation` (stored as a SHA-256 token digest, short expiry e.g. 24–72h, single-use, bound to the invited email/name).
   - Nami displays the one-time invite URL for the `DungeonMaster` to share out-of-band (Signal/iMessage/in-person) — and *optionally* emails it if Gmail SMTP is configured.
   - Visiting the invite link opens an onboarding wizard where the `Adventurer`:
     1. Sets their `Padlock::Password` (validated against length/bcrypt limits).
     2. Scans the TOTP QR code (or enters the Base32 secret manually) and **submits a live 6-digit TOTP code to verify enrollment** (do not activate TOTP or mark the invite consumed until verified!).
     3. Views and confirms saving their one-time `Padlock::RecoveryCode`s.
     4. Receives an authenticated `Session` and the `Padlock::Invitation` is atomically invalidated.

### 5.4 Optional vs. Mandatory TOTP

| Policy | Security | UX Friction (≤10 users) | Recommendation |
|---|---|---|---|
| **Mandatory for `DungeonMaster` AND `Adventurer`s** | **Highest (uniform AAL2)**; enables a single-screen login form (no password-only oracle); no weak-link accounts on a financial ledger | Low-to-moderate: every user must install an authenticator app (or use iCloud Passwords / 1Password / Bitwarden TOTP) once at onboarding | **Recommended if Nami is Internet-exposed** (Kamal public deployment) |
| **Mandatory for `DungeonMaster`, Optional for `Adventurer`s** | `DungeonMaster` is AAL2; `Adventurer`s without TOTP fall back to AAL1 (password-only) | Lowest friction for less technical family/household `Adventurer`s; requires a 2-step login flow or optional TOTP field | Reasonable fallback **only** if household members refuse authenticator apps (still strongly nudge enrollment) |

Given Nami holds personal/small-business financial data and modern OS password managers (Apple Passwords, Google Password Manager, 1Password, Bitwarden) all natively scan TOTP QR codes, **mandatory TOTP for all human `Character`s** is the cleanest, simplest, and most secure v1 default.

### 5.5 Minimal-Dependency Constraint (Rails 8.1 + Ruby 4.0)

Nami's [`Gemfile`](../../Gemfile) already includes everything needed for passwords, encryption, and rate limiting (`rails 8.1.4.1`, `bcrypt 3.1.22`, `solid_cache`, `solid_queue`, `sqlite3`). Only two TOTP-specific building blocks remain: **RFC 6238 TOTP math** and **QR code rendering**.

#### A. RFC 6238 TOTP Implementation: Zero-Gem Stdlib vs. `rotp`

| Approach | Runtime Dependencies | Code / Maintenance Surface | Verdict |
|---|---|---|---|
| **Ruby stdlib (`OpenSSL::HMAC` + `SecureRandom` + `ActiveSupport::SecurityUtils`)** | **0 gems** | ~55–70 lines of pure Ruby (RFC 4648 Base32 encode/decode, 8-byte big-endian counter pack `Q>`, `OpenSSL::HMAC.digest("SHA1", ...)`, dynamic truncation, constant-time window check, `otpauth://` URI builder) + RFC 6238 Appendix B test vectors | **Viable and clean**—RFC 6238 is tiny, stable (unchanged since 2011), and easily verified against the official [RFC 6238 Appendix B test vectors](https://datatracker.ietf.org/doc/html/rfc6238#appendix-B). Must be careful with Base32 padding/case handling and constant-time comparison. |
| **[`rotp`](https://github.com/mdp/rotp)** | **0 runtime dependencies** (stdlib `openssl` & `securerandom` only) | Maintained gem implementing RFC 4226 & RFC 6238, `ROTP::Base32`, `ROTP::TOTP#verify(code, drift_behind:, drift_ahead:, after:)` (built-in replay protection!), and `provisioning_uri` | **Very low dependency cost** (zero transitive gems, tiny pure-Ruby codebase, battle-tested replay `after:` API). |

#### B. QR Code Generation: `rqrcode_core` vs. `rqrcode` vs. Zero-Gem

| Approach | Runtime Dependencies | Pros & Cons |
|---|---|---|
| **[`rqrcode_core`](https://github.com/whomwah/rqrcode_core) + ~15-line inline SVG helper** | **0 runtime dependencies** (pure Ruby, requires Ruby ≥ 3.2; Nami runs Ruby 4.0.10) | **Best fit for Nami.** Generates the QR module matrix in pure Ruby without pulling in `chunky_png` (which `rqrcode` requires for PNG export). Rendering a matrix as an inline `<svg>` in an ERB partial takes ~15 lines, works without JavaScript, never leaks the `otpauth://` secret to a third-party QR API, and works seamlessly with Propshaft/Tailwind. |
| **[`rqrcode`](https://github.com/whomwah/rqrcode)** | 1 transitive gem (`chunky_png` + `rqrcode_core`) | Provides built-in `.as_svg`, `.as_png`, `.as_ansi` helpers, at the cost of pulling `chunky_png` (unnecessary if you only emit SVG). |
| **Zero-gem (Manual Base32 copy + `otpauth://` link only)** | **0 gems** | Eliminates QR scanning on phones—significant onboarding friction and typo risk. Never use an external QR image API (would transmit the plaintext TOTP secret to a third party!). |

> **Dependency verdict:** Either **zero gems** (stdlib TOTP + manual Base32—poor UX) or **1–2 zero-transitive pure-Ruby gems** (`rqrcode_core` + optionally `rotp`, adding 0 transitive gems and 0 system/JS dependencies) stays completely faithful to Nami's minimal-dependency vision.

### 5.6 Roadmap Compatibility: OAuth & Passkeys (WebAuthn)

Because every credential model under `Padlock::*` owns `holder_id` pointing to `Character` (`has_one` / `has_many`), adopting Password + TOTP in v1 is **100% additive** with Nami's long-term vision:

- **v1:** `Padlock::Username`, `Padlock::Password` (linked-list history of 5), `Padlock::Totp`, `Padlock::RecoveryCode`, `Padlock::Invitation`, `Padlock::Token` (for `Familiar`s).
- **v2 (Passkeys / OAuth):** Add `Padlock::Passkey` (WebAuthn credentials) and/or `Padlock::OauthIdentity`. Passkeys can serve as either a phishing-resistant replacement for Password + TOTP sign-in *or* a stronger second factor, fulfilling [NIST SP 800-63B-4](https://pages.nist.gov/800-63-4/sp800-63b.html)'s requirement to offer a phishing-resistant AAL2 option without tearing out v1 credentials.

---

## 6. Decision Framework & Recommendation Matrix

### Comparison Matrix

| Criterion | Magic Links + Sudo Password (`ADR-0002`) | Password + TOTP (Proposed v1) | Password + TOTP (v1) → + Passkeys (v2) |
|---|---|---|---|
| **Routine login assurance (NIST SP 800-63B-4)** | ≤ AAL1 (email OOB prohibited by §3.1.3) | **AAL2** (2 factors: knowledge + possession) | **Phishing-resistant AAL2 / AAL3** |
| **Email inbox compromise impact** | Full account takeover (all financial data) | **Zero** (unless email recovery is mistakenly added) | **Zero** |
| **SMTP required for login / bootstrap?** | **Yes** (plus special rake workaround) | **No** (100% self-contained) | **No** |
| **Phishing resistance (AiTM proxy)** | Low (phished magic link or email login) | Low-to-moderate (AiTM can relay TOTP) | **High** (origin-bound WebAuthn) |
| **Secret storage risk at rest** | Hashed password + hashed short-lived tokens | **Encrypted reversible TOTP secret** (requires `RAILS_MASTER_KEY` separation from DB backups) | Public keys only for Passkeys (low DB-leak blast radius) |
| **Lockout / recovery complexity** | Low (if email works); high if Gmail SMTP breaks | **Moderate** (needs recovery codes + `DungeonMaster` & CLI recovery) | Low (multiple synced passkeys + recovery codes) |
| **Implementation & gem footprint** | 0 extra gems; needs SMTP + anti-prefetch UI | 0–2 zero-transitive pure-Ruby gems (`rqrcode_core`, optionally `rotp`); no SMTP | Adds WebAuthn verification (`webauthn` gem + minimal JS) in v2 |
| **Login speed & daily UX** | Slower (switch to email client, wait for delivery, click) | Fast (~5s with password manager autofill + TOTP) | Fastest (1-tap FaceID/TouchID) |

### Concrete Recommendation for Nami v1

**Adopt Password + TOTP for Nami v1 and drop `Padlock::MagicLink`**, keeping Passkeys (`Padlock::Passkey`) on the v2 roadmap.

If you proceed, treat the following **10-point hardening checklist** as non-negotiable acceptance criteria for the v1 implementation:

1. **Encrypted TOTP secrets:** Store `Padlock::Totp#secret` (160-bit CSPRNG, Base32) using non-deterministic `ActiveRecord::Encryption` (`encrypts :secret`), never plaintext and never deterministic. Document separating `RAILS_MASTER_KEY` from SQLite backups.
2. **RFC 6238 §5.2 replay protection:** Store `last_used_timestep` on `Padlock::Totp` and atomically reject any verified timestep $T \le \text{last\_used\_timestep}$ inside a DB transaction.
3. **Standard TOTP parameters:** 160-bit secret, HMAC-SHA-1, 6 digits, 30-second step, $\pm 1$ step drift window, constant-time code comparison (`ActiveSupport::SecurityUtils.fixed_length_secure_compare`).
4. **Verified enrollment:** Never activate `Padlock::Totp` until the user submits a valid live 6-digit code from their authenticator app during onboarding/setup.
5. **Hashed single-use recovery codes:** Generate 8–10 CSPRNG codes ($\ge 80$ bits entropy each), display once at enrollment, store hashed in `Padlock::RecoveryCode`, require password + recovery code to sign in, and immediately invalidate used codes.
6. **No email-based auth/MFA bypass:** Do **not** implement self-service "reset password or disable TOTP via email." Use `DungeonMaster`-mediated out-of-band reset links for `Adventurer`s and server-side rake tasks (`padlock:dm:*`) for the `DungeonMaster`.
7. **Dual rate limiting & timing-safe login:** Apply `ActionController::RateLimiting` (`solid_cache`) by **both** IP address and normalized username/account; equalize timing on missing usernames (`authenticate_by` / dummy bcrypt); return generic error messages; prefer a single-screen form when TOTP is mandatory to avoid leaking password validity.
8. **Session, cookie & TLS setup:** Remember to uncomment `config.force_ssl = true` (and `config.assume_ssl = true` when deploying behind Kamal's SSL-terminating proxy per [`config/deploy.yml`](../../config/deploy.yml)) in [`config/environments/production.rb`](../../config/environments/production.rb) before going live—[`Authentication`](../../app/controllers/concerns/authentication.rb) follows Rails omakase defaults and relies on `ActionDispatch::SSL` to add the `Secure` cookie flag and HSTS. Rotate/create a fresh `Session` on login and revoke all other sessions on password/TOTP reset or recovery.
9. **Log & export scrubbing:** Keep `:otp`, `:secret`, `:passw`, and add `:recovery_code` (or matching key) to `filter_parameters`; ensure any future Nami export/backup feature excludes `padlock_*` secrets.
10. **Minimal dependencies:** Use Ruby stdlib or `rotp` (0 transitive deps) for RFC 6238 verification, and `rqrcode_core` (0 transitive deps) + a tiny inline SVG helper for offline QR rendering—never send `otpauth://` URIs to external QR services.

---

## References (Primary Sources)

### Standards & Security Guidelines
- **NIST SP 800-63B-4** — *Digital Identity Guidelines: Authentication and Authenticator Management* (finalized July/August 2025): [https://pages.nist.gov/800-63-4/sp800-63b.html](https://pages.nist.gov/800-63-4/sp800-63b.html) (Sections 3.1.1 Passwords, 3.1.3 Out-of-Band / Email prohibition, 3.1.4–3.1.5 OTP devices, 3.2.2 Password requirements & rate limiting, 3.2.5 Phishing resistance, 4.2 Lifecycle & recovery)
- **IETF RFC 6238** — *TOTP: Time-Based One-Time Password Algorithm* (May 2011): [https://datatracker.ietf.org/doc/html/rfc6238](https://datatracker.ietf.org/doc/html/rfc6238) (Sections 4, 5.1, 5.2 Validation & Replay Prevention, Appendix B Test Vectors)
- **IETF RFC 4226** — *HOTP: An HMAC-Based One-Time Password Algorithm* (December 2005): [https://datatracker.ietf.org/doc/html/rfc4226](https://datatracker.ietf.org/doc/html/rfc4226) (Section 4 R6 Shared Secret Length, Section 5.3 Dynamic Truncation, Section 7.3 Server Throttling)
- **Google Authenticator Key URI Format** — *`otpauth://` Provisioning URI Specification*: [https://github.com/google/google-authenticator/wiki/Key-Uri-Format](https://github.com/google/google-authenticator/wiki/Key-Uri-Format)
- **OWASP Authentication Cheat Sheet**: [https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html)
- **OWASP Multifactor Authentication Cheat Sheet**: [https://cheatsheetseries.owasp.org/cheatsheets/Multifactor_Authentication_Cheat_Sheet.html](https://cheatsheetseries.owasp.org/cheatsheets/Multifactor_Authentication_Cheat_Sheet.html)
- **OWASP Password Storage Cheat Sheet**: [https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html)
- **OWASP Forgot Password Cheat Sheet**: [https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html](https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html)

### Pi-hole v6 Primary Sources
- **Pi-hole Official Documentation** (v6 Webserver, API, 2FA/TOTP, App Passwords, CLI): [https://docs.pi-hole.net/](https://docs.pi-hole.net/)
- **Pi-hole v6 Release Announcement** (February 18, 2025): [https://pi-hole.net/blog/2025/02/18/introducing-pi-hole-v6/](https://pi-hole.net/blog/2025/02/18/introducing-pi-hole-v6/)
- **Pi-hole FTL Source & Security Advisories** (`src/api/auth.c`, `totp_secret`, `app_pwhash`): [https://github.com/pi-hole/FTL](https://github.com/pi-hole/FTL)

### Ruby, Rails 8.1 & Gem Primary Sources
- **Ruby on Rails Guides — Active Record Encryption**: [https://guides.rubyonrails.org/active_record_encryption.html](https://guides.rubyonrails.org/active_record_encryption.html)
- **Ruby on Rails Guides — Securing Rails Applications**: [https://guides.rubyonrails.org/security.html](https://guides.rubyonrails.org/security.html)
- **Rails API — `ActiveRecord::Encryption::Cipher::Aes256Gcm`**: [https://api.rubyonrails.org/classes/ActiveRecord/Encryption/Cipher/Aes256Gcm.html](https://api.rubyonrails.org/classes/ActiveRecord/Encryption/Cipher/Aes256Gcm.html)
- **Rails API — `ActiveModel::SecurePassword` (`has_secure_password`)**: [https://api.rubyonrails.org/classes/ActiveModel/SecurePassword/ClassMethods.html](https://api.rubyonrails.org/classes/ActiveModel/SecurePassword/ClassMethods.html)
- **Rails API — `ActionController::RateLimiting` (`rate_limit`)**: [https://api.rubyonrails.org/classes/ActionController/RateLimiting/ClassMethods.html](https://api.rubyonrails.org/classes/ActionController/RateLimiting/ClassMethods.html)
- **Rails API — `ActiveSupport::SecurityUtils.fixed_length_secure_compare`**: [https://api.rubyonrails.org/classes/ActiveSupport/SecurityUtils.html](https://api.rubyonrails.org/classes/ActiveSupport/SecurityUtils.html)
- **Ruby Standard Library — `OpenSSL::HMAC`**: [https://docs.ruby-lang.org/en/master/OpenSSL/HMAC.html](https://docs.ruby-lang.org/en/master/OpenSSL/HMAC.html)
- **Ruby Standard Library — `SecureRandom`**: [https://docs.ruby-lang.org/en/master/SecureRandom.html](https://docs.ruby-lang.org/en/master/SecureRandom.html)
- **`rotp` (Ruby One Time Password)**: [https://github.com/mdp/rotp](https://github.com/mdp/rotp)
- **`rqrcode_core` (Zero-dependency pure-Ruby QR encoder)**: [https://github.com/whomwah/rqrcode_core](https://github.com/whomwah/rqrcode_core)
- **`rqrcode` (QR renderer wrapping `rqrcode_core` + `chunky_png`)**: [https://github.com/whomwah/rqrcode](https://github.com/whomwah/rqrcode)

### Nami Repository Grounding
- [`docs/general-vision-and-scope.md`](../general-vision-and-scope.md)
- [`docs/adr/0001-character-sti-identity-hierarchy.md`](../adr/0001-character-sti-identity-hierarchy.md)
- [`docs/adr/0004-padlock-password-and-totp-authentication.md`](../adr/0004-padlock-password-and-totp-authentication.md) (supersedes deleted `ADR-0002`)
- [`GLOSSARY.md`](../../GLOSSARY.md)
- [`Gemfile`](../../Gemfile) & [`db/schema.rb`](../../db/schema.rb)
- [`app/models/padlock/username.rb`](../../app/models/padlock/username.rb) & [`app/controllers/sessions_controller.rb`](../../app/controllers/sessions_controller.rb)
