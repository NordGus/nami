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

**Padlock**:
A credential, onboarding, or authentication mechanism associated with a **Character** (such as a username, magic link, password, or invitation).
_Avoid_: Auth method, Credential
