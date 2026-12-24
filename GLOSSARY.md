# Nami

Personal finance and small-business accounting platform structured around a tabletop-RPG-inspired campaign metaphor.

## Language

### Identity & Authentication

**Character**:
The core identity of any actor in Nami, permanently classified as a **Dungeon Master**, an **Adventurer**, or a **Familiar**.
_Avoid_: User, Account, Actor

**Adventurer**:
A human **Character** who uses Nami to navigate their personal finances and campaigns.
_Avoid_: Member, Regular user, Normal user

**Dungeon Master**:
The single human **Character** holding permanent global administrative authority over the Nami instance, alongside full access to personal finance and campaign features.
_Avoid_: Admin, Superuser, System admin

**Familiar**:
A non-human **Character** (bot or AI agent) owned by a **Master**, inheriting its **Master**'s permissions by default unless explicitly restricted.
_Avoid_: Bot, Agent, Service account

**Master**:
The human **Character** (**Adventurer** or **Dungeon Master**) who owns a **Familiar**.
_Avoid_: Owner, Summoner

### Padlocks

**Padlock**:
A credential, onboarding, recovery, or authentication mechanism associated with a **Character** (such as a username, password, TOTP authenticator, recovery code, invitation, or token).
_Avoid_: Auth method, Credential

**Password**:
A secret **Padlock** held by a human **Character** for routine sign-in alongside an authenticator app code and for confirming high-risk actions.
_Avoid_: Login password, Sudo password

**Recovery Code**:
A single-use backup **Padlock** held by a human **Character** to regain access when their authenticator app is unavailable.
_Avoid_: Backup code

### Ledgers

**Ledger**:
A self-contained financial book and workspace for personal finances or a small business, led by a **Leader**.
_Avoid_: Workspace, Book

**Leader**:
The human **Character** (**Adventurer** or **Dungeon Master**) who owns and leads a **Ledger**.
_Avoid_: Owner, Ledger admin

**Active Ledger**:
A **Ledger** that has not been deleted and remains available for use.
_Avoid_: Live ledger, Open ledger, Non-deleted ledger

**Selected Ledger**:
The **Active Ledger** currently chosen for a human **Character**'s session.
_Avoid_: Active ledger, Current ledger, Open ledger
