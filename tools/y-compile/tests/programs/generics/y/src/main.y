-- The program: uses `generics`, so that it is built and run.
component main


import:
    generics: larger


----------------------------------------------------------------------------
Finds the larger of two numbers, and does nothing with it.
----------------------------------------------------------------------------
function main():
    largest = larger(3, 7)
