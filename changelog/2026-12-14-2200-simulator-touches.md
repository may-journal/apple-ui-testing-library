### 2026.12.14.2200

> An app's in-process UI tests drag, double tap and use system UI controls on an iOS Simulator, with no Mac pointer needed.

- Feat: on an iOS Simulator, `drags(_:by:speed:)`, `doubleTaps` and a menu control that answers no press send a finger's touch
- Feat: the window hit-tests each touch, and its gesture recognizers, SwiftUI's included, hear it
- Fix: a menu control whose activation point SwiftUI has yet to work out is pressed at its middle
- Test: requirement 0014 drags and flicks a pan recognizer, and 0003.7 and 0011.1 run on the Simulator too
- Docs: `make requirements` runs the touch tests on a Simulator it makes, and the platforms table names it
