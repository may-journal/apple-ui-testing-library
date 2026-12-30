# 0018 Sharing a Mac with my app

## Why

My Mac tests draw screens in a window of their own, beside the window of my app. A picture shows that window as my app's front one, and my app keeps its keys and can quit.

## Measurement

tests with a window of their own that look like my app and leave it alone

-

tests with a window of their own

## Requirements

1. Shows a window in front
   1. GIVEN Developer has a page on a Mac that runs under its bar
   2. GIVEN its bar opens a sheet
      1. WHEN I picture the page
         1. THEN the window has its three buttons in color
         2. THEN the page reaches the window's top edge
         3. THEN the bar draws as a front window's does
      2. WHEN I picture the sheet
         1. THEN the sheet draws as a front window's does
         2. THEN the person at the Mac keeps their focus
2. Ends a failed test's menu
   1. GIVEN Developer has a test on a Mac that fails with a menu open
      1. WHEN that test ends
         1. THEN its menu closes
         2. THEN a menu still in use stays open
3. Leaves my app its keys after a sheet
   1. GIVEN Developer has a Mac app that says it is in front
      1. WHEN a tested screen's sheet has closed
         1. THEN my app's window still hears my keys
