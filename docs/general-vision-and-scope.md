# Namin Technical Documentation

## Abstract

Nami, named after the Straw Hat Pirates navigator and resident money lover character from One Piece, is tough out to be
not only a personal finances control platform, but also as an experiment on how to structure a modern Ruby on Rails
full-stack application with the following requirements:

## Requirements

- Self-hosted with minimal dependencies.
  - Mostly the entire Ruby on Rails Framework, minimal to no additional Ruby dependencies.
  - Implemented using the new Solid backend for Cache, ActionCable and ActionJob.
  - Minimal to zero system dependencies, aside from the ones required by Ruby on Rails.
  - Minimal to zero JavaScript dependencies, bundlers or preprocessors, aside from the ones required and provided by
  Ruby on Rails and Tailwind CSS.
  - Modern JavaScript and CSS standards that are supported by Chromium-based browsers.
  - Easy to deploy using Kamal and Containers.
- Flexible Authentication model.
  - Implementing first a magic-link authentication model
  - Adding a password to work as the user's sudo password.
  - Easily extendable to include OAuth from different providers and Passkeys.
- Simple Authorization model.
  - Modeled using a two tier system using a global model section and multi-tenant section that separate global application
  scope from ledger-specific documentation, each ledger works as a tenant.
  - Simple role-based level of access owner/admin, editor and viewer.
  - And global roles to manage the global configurations of the platform.
- Data Sandboxing modeled using [ActiveRecord::Tenanted](https://github.com/basecamp/activerecord-tenanted).
- A weighted directed graph data-structure-based model to define and store user's transaction ledgers (the `Ledger Graph`).
  - Build using to simple concept Account nodes and Transaction edges Ledgers.
  - Simple and reliable to build interesting features over it.
  - Transaction edges should be able to model the concept that it can be issued one day and be executed in the future.
  - Account nodes should be able to have child Account nodes. For the `Ledger Graph` parent Account nodes and child
  Account nodes on the graph, but child Account nodes store a reference to its parent. Enabling a `Accounts Tree` to
  build future powerful features and quality-of-life features.
  - A file system for users to have a centralized and flexible storage for all their financial documentation.
    - Design over a file tree data structure so the user can work with a familiar UX like, Google Drive, OneDrive,
    iOS/iPadOS Files, macOS Finder and Windows File Explorer.
    - Flexible enough to attach to any record in the data model.
    - Store multiple versions of files.
    - Be easily searchable.
    - Using [ActiveRecord's delegated_types](https://guides.rubyonrails.org/association_basics.html#delegated-types) sound
    like a solution for these. Allowing us to borrow the UNIX/Linux concept of inodes for our implementation (this comparison
    is an analogy, not a literal reimplementation or port of the same concept)
- Enable Budgeting.
  - Allow the user to define their own budgeting cycle.
  - Store their fixed costs/transactions.
  - Give the user a clear view of their financial health.
- Gamify personal finances.
  - Steal Xbox's Achievements system or PlayStation's Trophies.
    - These can allow us to hide some fun Easter Eggs.
  - Allow the user to set custom Goals and Targets, and the platform should react to them.

## Technical considerations
  - Nami is not a horizontal scalable application.
  - There will only be three processes running at all times: Web Server, SolidQueue and ActionCable.
  - Sessions are stored on the database.
  - There will be no more than 10 users at maximum.
    - So SQLite with Rails' defaults are enough.
  - Nami is more like a Network-accessible platform that behaves like a desktop single computer application. 
  - No Build JavaScript is needed to simplify deployment and stability.
    - So the new Propshaft is enough.
  - Background Jobs are heavily used, so concurrent programming is a given. Some of their uses:
    - For heavy database calculations.
    - Communications between subsystems, like event handlers.
    - Communications between data sandboxes.
    - Session expiration.
  - There will be heavy use of WebSockets (ActionCable) for realtime interactivity/reactivity.
    - Notifications.
    - UI refresh.
  - Email notifications will be implemented using the application administrator's own Gmail.
    - This makes the email notifications central for notifications, summaries, etc.
    - This opens the use of the user's email as an avenue for agent integration, while leaving the door open for an MCP
    or a CLI.
    - There's needs to be some kind of manual, shipped alongside the application, and/or automated script, via rake,
    and/or a settings view to make this easier to set up.
      - In case we go for the settings view route, a rake magic-link tasks needs to be setup so the administrator can sign
      in as themselves if the configuration is missing.
        - This makes a password login required to work as a kind of sudo password for this action to take place.

> [!note]
> This repository is also going to work as a test bed for making my own skills and customizing my harness setup, so I'm
> not adding `.agents` directory into my .gitignore because of these.
