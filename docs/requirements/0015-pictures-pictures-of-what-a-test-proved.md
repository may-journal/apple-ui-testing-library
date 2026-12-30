# 0015 Pictures of what a test proved

## Why

I name a moment in a requirement test I already have, and a capture run saves a picture of it. Beside the picture I get what the test did and where each part sits, so nobody measures pixels.

## Measurement

named moments whose picture and file match the screen

-

named moments

## Requirements

1. Names a picture
   1. GIVEN Developer has a requirement test in a capture run
      1. WHEN I name a moment in it
         1. THEN the picture carries the requirement's ID with the moment
         2. THEN its file holds both
2. Costs a normal run nothing
   1. GIVEN Developer has a test that names a moment
      1. WHEN I run it outside a capture run
         1. THEN it goes on at once
         2. THEN my own step never runs
3. Waits for a still screen
   1. GIVEN Developer has a screen that comes to rest
   2. GIVEN a screen that never rests
      1. WHEN I picture the first
         1. THEN the picture shows it at rest
      2. WHEN I take the second
         1. THEN the failure says it never held still
4. Runs my own step first
   1. GIVEN Developer has a shutter with a step that changes the app
      1. WHEN I name a moment
         1. THEN the picture shows the change
5. Saves what the test did
   1. GIVEN Developer has a test with two named moments
   2. GIVEN it types before the first
   3. GIVEN it types again before the second
   4. GIVEN it taps before the second
      1. WHEN I read their files
         1. THEN each lists its acts by label
         2. THEN the second names the first
         3. THEN neither holds the typed words
6. Saves where each part sits
   1. GIVEN Developer has a red button on screen
      1. WHEN I name a moment
         1. THEN the button's saved place covers only the red in the picture
7. Follows the look and window asked for
   1. GIVEN Developer has a capture run that asks for a look
   2. GIVEN it asks for a window
      1. WHEN I name a moment
         1. THEN the picture has that look
         2. THEN it fills that window
8. Answers a script that counts
   1. GIVEN Developer has a capture script that names pictures by number
      1. WHEN I ask for picture 1
         1. THEN the script finds `1.wants`
         2. THEN I get `1.png`
