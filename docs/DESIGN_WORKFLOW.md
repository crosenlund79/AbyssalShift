# Collaborative Design Workflow

**Default state: DISCUSS, NOT BUILD.** Global work constraints live in `docs/GODOT_CLAUDE_GUIDELINES.md`.

## Responsibilities and approval

- **User:** Owns creative vision and is the **only approval authority** for features, tasks, changes to standards, exceptions and merges.
- **ChatGPT:** Helps brainstorm, document decisions and propose scoped tasks. Its plans are **not authorization**.
- **Claude Code:** Checks the actual repository, challenges feasibility and suggests minimal designs; implements only explicitly approved work. Its plans are **not authorization**.
- **`docs/PROJECT_BRIEF.md`:** Single shared handoff record for confirmed decisions, proposed ideas and current approved objective. No second task template or parallel source of truth.

## Two-pass commissioning for substantial work

For substantial, interconnected or creatively ambiguous commissions, Claude must first perform a read-only preflight against the actual repository and intended scope. Verify project identity and branch. Report genuine technical blockers, dependencies, missing gameplay decisions, significant creative assumptions and simpler implementation options. Separate owner decisions from routine technical choices Claude can make independently. Keep the report concise; do not edit files, create branches, run extensive tests or build during preflight. Preflight approval is not implementation approval. ChatGPT and the user reconcile the findings into one complete commission; implementation begins only after explicit user approval in the current conversation. Prefer continuing in the same Claude thread when practical. Small fixes and clearly defined adjustments can skip the separate review; the user may explicitly override the gate.

Prefer pragmatic calculations and approximations over unnecessary simulations when they achieve the intended experience. Accept artistic iteration rather than attempting to guarantee visual quality through speculative engineering. Technical verification belongs to Claude; gameplay and artistic acceptance belong to the user. For approved prototype work, keep verification focused on essential changed behavior and integration, subject to guideline 2 or an explicit user-approved testing exception; do not perform exhaustive unrelated regression testing. Provide a concise manual playtest checklist, known limitations and, when authorized, one final playable build. Use internal recovery checkpoints only within approved source-control rules.

## Steps

1. **Review / design.** User describes concept or asks for pack review; assistants propose approaches and trade-offs without implementing.
2. **Confirm.** Record *only user-confirmed* decisions in the brief and label pending ideas as proposals.
3. **Authorize.** User explicitly approves the next objective and acceptance criteria in their message in the current conversation. The brief records that approval; it never grants one.
4. **Implement.** Claude checks repository state, changes only the approved scope, tests affected modules/interfaces and reports any out-of-scope discoveries without acting on them.
5. **Review.** User decides whether the result is accepted or needs an approved correction; no self-generated follow-on tasks.

For a new game, begin with the smallest valuable objective that permits meaningful evaluation; complementary objectives may be bundled within the approved limits of guideline 7. For this master pack, review documentation changes before promotion to `main`.
