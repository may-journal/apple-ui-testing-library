### 2026.12.29.1717

> Drags keep working on a Mac after a page with a toolbar has closed and the app's window took another size.

- Fix: a drag finds the window's own pointer area, even behind a hover area a closed toolbar left there.
- Fix: a hover and a pinch look for the same area, so they find it too.
- Test: requirement 0012.4 drags a card after a toolbar has closed and the window took another size.
