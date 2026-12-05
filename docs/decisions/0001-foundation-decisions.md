# ADR 0001 — Foundation Decisions

- **Status:** Accepted
- **Date:** 2026-12-05

## Context
NAKservis! is built by a lean team on a MacBook Neo (8 GB RAM, macOS native).
The system must protect transaction integrity from day one.

## Decisions
| Area | Decision | Reason |
|---|---|---|
| Repository | Monorepo (`apps/`, `docs/`, `infrastructure/`) | One history for API, apps and docs |
| Backend | Laravel 13 (PHP 8.5), REST API | Mature, batteries-included, fast for a lean team |
| Architecture | Modular monolith | Clear domain boundaries without microservice overhead |
| Database | PostgreSQL 17, UUID primary keys | Strong constraints, transactional integrity |
| Mobile | Flutter (Customer + Supplier apps) | One codebase for iOS and Android |
| Admin | Next.js | Web dashboard |
| Queue / cache | Laravel `database` driver first; Redis when load justifies it | Saves RAM on an 8 GB machine |
| Local runtime | Native macOS services, no Docker | Saves RAM |

## Consequences
- Booking status and payment status are separate state machines.
- Financial records are append-only (no silent update/delete).
- Docker, Redis and Kubernetes are revisited by a new ADR when needed.
