# 0014 Touches on an iOS Simulator

## Why

I drag by touch on an iOS Simulator, in process, with no Mac pointer. A shared build machine runs these tests with no certificate, profile or Apple account. Requirements 0003.7 and 0011.1 run there too, so a menu control opens and a double tap lands by touch.

## Measurement

touches that reach the views a finger reaches
-
touches

## Requirements

1. Drags past a recognizer's threshold
   1. GIVEN Developer has a view whose pan recognizer reports its states
      1. WHEN I drag it slowly by a set offset
         1. THEN the recognizer ends after it began
         2. THEN the finger moved by that offset
         3. THEN it let go still
2. Flicks
   1. GIVEN Developer has a view whose pan recognizer reports its speed
      1. WHEN I flick it a short way on a Simulator
         1. THEN it let go moving fast
3. Refuses where no touch reaches
   1. GIVEN Developer has a view that shows a hover state
   2. GIVEN a view that counts pinches
      1. WHEN I hover over the first on a Simulator
         1. THEN the failure says a hover needs a Mac
      2. WHEN I pinch the second on a Simulator
         1. THEN the failure says a pinch needs a Mac
