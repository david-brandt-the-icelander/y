-- The program: uses `shapes`, so that it is built and run.
component main


import:
    shapes: area_of, square


----------------------------------------------------------------------------
Measures a square, and does nothing with its area.
----------------------------------------------------------------------------
function main():
    size = area_of(square(side: 2))
