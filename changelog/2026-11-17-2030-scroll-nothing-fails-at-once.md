### 2026.11.17.2030

> A scroll on a screen with nothing to scroll fails at once instead of at the five-second deadline.

- Fix: `scrolls` fails once two settled reads match with nothing to scroll, and says when the page fits.
- Fix: on the Mac, a scroll view whose content fits no longer counts as scrolled.
- Test: requirements 0004.6 to 0004.8 cover no scroll view, a page that fits, and rows that load late.
- Docs: the `scrolls` doc comment and the user journey say how long a scroll waits.
