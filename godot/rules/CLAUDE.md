# rules: rules for Claude
The charter's rules as plain code: no scenes, no physics, no network. How others use them: `docs/ARCHITECTURE.md` (Run rules); the rules themselves: `docs/CHARTER.md`.
- Nothing here may contradict the charter. If it doesn't decide something, ask; don't decide it here silently.
- Only the host changes a `Run`, and only through `Run`'s own calls, never through `run.truck`, `run.statue` or a `RunPerson`. A call the rules don't allow returns false and changes nothing.
- One file per job: `run.gd` (the way, who may do what), `run_person.gd`, `run_truck.gd`, `run_statue.gd`, `run_ending.gd` (what the buyer pays, end screen), `run_news.gd` (which signals), `run_route.gd`.
- Every number is in `run_tuning.tres`, with a comment in `run_tuning.gd`. None in code.
- A new piece of state goes in its `to_data()` and `from_data()`, in `_busy_run()` of `test_run_data.gd`, and, if somebody shows it, in `RunNews`.
- Chance comes from the run's seed, so tests and copies agree.
- Tests use round numbers of their own (`RunTestKit`). The real ones are proved by a whole run by script (`game/trip/playthrough`): run one after every change of the tuning.
- Check: `tools/test.sh --only=rules`.
