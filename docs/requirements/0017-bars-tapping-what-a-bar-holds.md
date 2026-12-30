# 0017 Tapping what a bar holds

## Why

I tap a page's bar as I tap the page. Each tap runs once, and my pictures' files say which one it was.

## Measurement

taps on a bar that run once and are noted once

-

taps on a bar

## Requirements

1. Taps a bar's button
   1. GIVEN Developer has a page with a button in its bar
      1. WHEN I tap it
         1. THEN its action runs once
         2. THEN the next picture's file holds one tap with its label
2. Picks a part of a bar's picker
   1. GIVEN Developer has a bar with a segmented picker
      1. WHEN I tap a part
         1. THEN the page shows that part
         2. THEN I hear it is selected
         3. THEN the next picture's file holds one tap with its label
3. Opens a full bar's More
   1. GIVEN Developer has more bar buttons than a phone's width holds
      1. WHEN I tap More
         1. THEN I hear the buttons that did not fit
      2. WHEN I tap one
         1. THEN its action runs
         2. THEN the next picture's file holds both taps
4. Taps into a submenu
   1. GIVEN Developer has a menu with a menu inside
      1. WHEN I tap the inner menu
         1. THEN I hear only its items
      2. WHEN I tap one
         1. THEN that item's action runs
         2. THEN the next picture's file holds each tap
5. Leaves my app its keys
   1. GIVEN Developer has a Mac app with a window of its own that hears the keys
      1. WHEN a bar's menu closes on the tested screen
         1. THEN that window hears the next key
      2. WHEN the screen closes
         1. THEN no key is lost
6. Goes back past a bar
   1. GIVEN Developer has pushed a page with buttons in its bars
      1. WHEN I go back
         1. THEN the page behind returns
         2. THEN the next picture's file holds one act for it
7. Taps Back by its name
   1. GIVEN Developer has a bar whose Back is the system's own
      1. WHEN I tap the button named Back
         1. THEN it is pressed once
      2. WHEN I go back while nothing else answers
         1. THEN that Back is pressed for me
