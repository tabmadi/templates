# Agent guide

Read [README.md](README.md) first. Its [Conventions](README.md#conventions) section is the rule set for every submodule.

- A change to a convention starts in its source repo. Then apply it to every repo of the same size in the same pass. Never leave one repo out.
- Each submodule has its own `AGENTS.md`. Read it before you change that repo.
- After a change to a copied file, run `scripts/check-drift.sh`.
- Commit inside each changed submodule first, then commit the new pointers here. Never push.
- No backward compatibility. Never commit a command, option, or config field that exists only for a migration, such as a rename map or a deprecated fallback. Run the migration once by hand, and commit only the end state.
- agent-template is python-template with the agent layer added. A change to python-template goes to agent-template in the same pass.
- A periodic review of a platform follows its `docs/guide/periodic-review.md`, per its ADR-0004, and the Periodic review section of its `template/AGENTS.md`. Review both platforms together.
  - In stages 3, 4, and 5, compare them: one kind of thing gets one answer in both.
  - In stage 5, also list each tabkit command that no repo calls and each tabkit rule that no repo turns on.
  - After the fix pass, run `scripts/check-drift.sh`.
- Another OS or CPU, such as macOS, Windows, or ARM, is not our concern. Never add a workaround, a support note, or a CI job for one. See "One machine" in the README.
