# 0013 Reordering a list row

## Why

I move a list row by its reorder handle, as a person does in edit mode, in process and off screen.

## Measurement

reorders that leave the list in the new order
-
reorders

## Requirements

1. Dragging a row's handle reorders the list
   1. GIVEN Developer has an iOS list in edit mode
      1. WHEN I drag a row's reorder handle onto another row's handle
         1. THEN the list shows the rows in the new order
