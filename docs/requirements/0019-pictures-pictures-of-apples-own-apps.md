# 0019 Pictures of Apple's own apps

## Why

I do the same task in Photos or Reminders, over the samples my own app shows. I name moments there as I do in my app, so a page compares the two on real screens.

## Measurement

named moments in Apple's apps whose picture and file match the screen

-

named moments in Apple's apps

## Requirements

1. Opens Photos on my photos
   1. GIVEN Developer has a simulator with photos of its own
   2. GIVEN three sample photos
      1. WHEN I open Photos on my samples
         1. THEN the library shows only them
         2. THEN it follows the order taken
2. Opens Reminders on my lists
   1. GIVEN Developer has two sample lists
      1. WHEN I open Reminders on them
         1. THEN it shows both
      2. WHEN I open it again on one
         1. THEN it shows only that one
3. Pictures a moment there
   1. GIVEN Developer has Reminders open in a capture run
      1. WHEN I name a moment
         1. THEN its file has the form my own app's has
      2. WHEN I open a list before the next one
         1. THEN that file lists the tap
      3. WHEN I name one while I edit a field
         1. THEN the failure says to end editing
4. Follows the look asked for
   1. GIVEN Developer has a capture run that asks for a look
      1. WHEN I name a moment in Reminders
         1. THEN the picture has that look
5. Names the step that stopped
   1. GIVEN Developer has a named step that taps a control
      1. WHEN Apple's app lacks that control
         1. THEN the failure names the step
         2. THEN it names the control
      2. WHEN a sample photo is missing
         1. THEN the failure names the loading step
6. Costs Photos nothing in a normal run
   1. GIVEN Developer has a test that names a moment in Photos
      1. WHEN no script is there to take it
         1. THEN the test goes on at once
