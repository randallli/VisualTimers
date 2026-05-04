# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Architecture & Design Principles

When writing or modifying code in this repository, adhere to the following principles:

### Clean Architecture
- Separate concerns into distinct layers (e.g., domain/entities, use cases, interface adapters, frameworks/drivers).
- Dependencies point inward: outer layers depend on inner layers, never the reverse.
- Keep business logic independent of frameworks, UI, and external services.
- Use dependency inversion at layer boundaries (depend on abstractions, not concretions).

### SOLID Principles
- **Single Responsibility**: Each class/module has one reason to change.
- **Open/Closed**: Open for extension, closed for modification — extend behavior without altering existing code.
- **Liskov Substitution**: Subtypes must be substitutable for their base types without breaking correctness.
- **Interface Segregation**: Prefer many small, focused interfaces over large general-purpose ones.
- **Dependency Inversion**: Depend on abstractions, not on concrete implementations.

### Composition Over Inheritance
- Prefer composing behavior from small, focused components over deep inheritance hierarchies.
- Use inheritance only for genuine "is-a" relationships with stable, well-defined contracts.
- Favor injecting collaborators (strategies, services, mixins/traits) over extending base classes to gain functionality.
