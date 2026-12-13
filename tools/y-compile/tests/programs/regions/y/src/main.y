-- The program: uses `regions`, so that it is built and run.
component main


import:
    regions: add_one, counter


----------------------------------------------------------------------------
Adds one to a counter of its own.

system: The root capability, which has nothing to give here, as system.
----------------------------------------------------------------------------
function main(injected system):
    inject(tally = shared.new(counter(count: 0))):
        add_one()
