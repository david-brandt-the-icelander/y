-- The program: uses `narrowing`, so that it is built and run.
component main


import:
    narrowing: letters_of


----------------------------------------------------------------------------
Counts the letters of a word, and does nothing with them.
----------------------------------------------------------------------------
function main():
    counted = letters_of(optional.some("owl"))
