-- The program: uses `ensures`, so that it is built and run.
component main


import:
    ensures: clamped


----------------------------------------------------------------------------
Keeps a number in range, and does nothing with it.
----------------------------------------------------------------------------
function main():
    kept = clamped(7)
