stewards shatterbelt.stewards

-------------------------------------------------------------------------------------------------------
Whoever decides what Shatterbelt is for: its journeys, its rules and its words. In this repository, the owner of the
language.
-------------------------------------------------------------------------------------------------------
steward shatterbelt_owner:
    topics:
        meaning
        terminology
        licence
        privacy
    attested by:
        person


-------------------------------------------------------------------------------------------------------
Whoever maintains the example's code and its lowering: the toolchain developers, people or agents.
-------------------------------------------------------------------------------------------------------
steward example_maintainers:
    topics:
        code
        security
        operations
    attested by:
        person
        agent, up to risk low, applying rules_follow_the_reference


-- A requirement's criteria say what the cited part of the browser game says, with the same numbers.
review rule rules_follow_the_reference:
    applies to:
        every requirement
