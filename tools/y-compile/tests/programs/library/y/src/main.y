-- The program: uses `library`, so that it is built and run.
component main


import:
    library: lowered


----------------------------------------------------------------------------
Lowers a letter, and does nothing with it.
----------------------------------------------------------------------------
function main():
    lower = lowered('A')
