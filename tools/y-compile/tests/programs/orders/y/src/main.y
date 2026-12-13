-- The program: uses `orders`, so that it is built and run.
component main


import:
    orders: priorities_above, priority


----------------------------------------------------------------------------
Counts the priorities above the normal one, and does nothing with them.
----------------------------------------------------------------------------
function main():
    above = priorities_above(priority.normal)
