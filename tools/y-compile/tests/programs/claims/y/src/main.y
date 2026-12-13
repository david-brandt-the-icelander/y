-- The program: uses `claims`, so that it is built and run.
component main


import:
    claims: checksum


----------------------------------------------------------------------------
Checks a text, and does nothing with its checksum.
----------------------------------------------------------------------------
function main():
    crc = checksum("y")
