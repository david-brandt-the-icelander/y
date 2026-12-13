-- The program: uses `decimals`, so that it is built and run.
component main


import:
    decimals: total_of


----------------------------------------------------------------------------
Adds a price and a fee, and does nothing with the sum.
----------------------------------------------------------------------------
function main():
    total = total_of(price: 1.00, fee: 0.005)
