# 0016 Pictures of any screen

## Why

I name a moment on whatever screen my test has reached, such as a sheet, a form or a slow fade. The picture is as clean as one of a page at rest, and it never spoils the test or another picture.

## Measurement

named moments on a busy screen whose picture and file are right

-

named moments on a busy screen

## Requirements

1. Gives a field its keyboard back
   1. GIVEN Developer has a field with a keyboard of its own
      1. WHEN I name a moment while it is edited
         1. THEN the picture hides that keyboard
         2. THEN the field has it again after
2. Waits for a late field
   1. GIVEN Developer has a field that starts being edited after the page shows
      1. WHEN I name a moment before that
         1. THEN the picture hides the field's cursor
3. Pictures a dark sheet
   1. GIVEN Developer has a capture run that asks for dark
   2. GIVEN a page that opens a sheet
   3. GIVEN a page that opens an alert
      1. WHEN I name a moment over each
         1. THEN the sheet is dark
         2. THEN the alert is dark
4. Starts each case fresh
   1. GIVEN Developer has a test with two cases
      1. WHEN each case names its own moment
         1. THEN neither file names the other's picture
         2. THEN neither holds the other's acts
5. Refuses a name used twice
   1. GIVEN Developer has a moment pictured in this run
      1. WHEN I name it again
         1. THEN the failure names it
         2. THEN its first picture stays
6. Waits out a slow fade
   1. GIVEN Developer has a screen that fades by one shade at a time
      1. WHEN I name a moment
         1. THEN the picture shows the end of the fade
7. Hides a tablet's date
   1. GIVEN Developer has a page as wide as a tablet
      1. WHEN I picture it
         1. THEN the picture has no status bar
         2. THEN the bar is back after
8. Leaves out what scrolled away
   1. GIVEN Developer has a short list with more rows than it shows
      1. WHEN I name a moment
         1. THEN only the rows in view have a place
