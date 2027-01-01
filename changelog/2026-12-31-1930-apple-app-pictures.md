### 2026.12.31.1930

> A page can compare an app with Apple's Photos or Reminders on real screens, over the same samples.

- Feat: `SystemSession.photos` and `SystemSession.reminders` load a test's sample photos or lists on a simulator, then open Apple's app past its welcome.
- Feat: `moment("open")` on a system session saves what `Shutter` does, in the light or dark look a capture run asks for.
- Feat: `step("Open the album")` puts a step's name in its failure, for when Apple moves a control.
- Build: `make requirements-e2e` takes `ONLY`, `PICTURES` and `LOOK`, to run some tests or shoot their moments, and leaves the simulator in its own look.
