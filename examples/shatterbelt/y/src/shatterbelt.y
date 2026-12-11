domain shatterbelt

-------------------------------------------------------------------------------------------------------
Shatterbelt: a ship in a drifting belt of rock, shooting the rocks apart before they hit it, for as long as its ships
last. A desktop game, after the browser game of the same name.

stewards: shatterbelt_owner for meaning, terminology, licence and privacy, example_maintainers for code, security and
  operations.
boundaries: Journeys belong to the subdomains flying, standing and together; this domain holds the actors, the journey
  groups, the terms, the citations and the stewards.
cites: browser_game
-------------------------------------------------------------------------------------------------------
domain shatterbelt:
    ranking:
        importance: supporting


-------------------------------------------------------------------------------------------------------
A person playing Shatterbelt on their own computer.

goals: Break as much rock as they can, and do better than they did before.
reach: The game's window and the keyboard, on their own computer.
cites: browser_game.how_to_play
-------------------------------------------------------------------------------------------------------
actor player is person:
    roles:
        -- At the title screen, between games: not flying.
        onlooker

        -- Flying a game: has ships, or is waiting for the next one.
        pilot


-------------------------------------------------------------------------------------------------------
Someone reading the public high-score table, who may never have played.

goals: See who flies best.
reach: The public scores page (planned).
cites: browser_game.high_score_table
-------------------------------------------------------------------------------------------------------
actor visitor is person


-------------------------------------------------------------------------------------------------------
The browser game's server, which issues each game's seed, replays every submitted game, and keeps the public table.
It answers only players signed in to icelander.net with the role games:play.

cites: browser_game.high_score_table
-------------------------------------------------------------------------------------------------------
actor scores_service is external_system for service shatterbelt.standing.scores_service:
    cannot:
        signed_out_submissions


-------------------------------------------------------------------------------------------------------
The games hub's lobby and relay, where friends meet and their controls are passed between them in lockstep.

cites: browser_game.playing_online
-------------------------------------------------------------------------------------------------------
actor games_hub is external_system for service shatterbelt.together.match_relay:
    cannot:
        signed_out_matches


-- A game sent to the scores service by someone who has not signed in to icelander.net.
property signed_out_submissions


-- A match joined by someone who has not signed in to icelander.net.
property signed_out_matches


-------------------------------------------------------------------------------------------------------
Everything a player does in Shatterbelt.
-------------------------------------------------------------------------------------------------------
journey group playing:
    contains:
        shatterbelt.flying.fly_alone
        shatterbelt.standing.beat_my_best


-------------------------------------------------------------------------------------------------------
Everything a player does in Shatterbelt, alone or with friends.

why: Flying with friends, and the public table, are what the browser game adds to flying alone.
-------------------------------------------------------------------------------------------------------
planned journey group playing:
    contains:
        shatterbelt.flying.fly_alone
        shatterbelt.standing.beat_my_best
        shatterbelt.standing.climb_the_table
        shatterbelt.together.fly_with_friends


-------------------------------------------------------------------------------------------------------
Measuring oneself against other pilots.

why: A group for the journeys where a score is compared with someone else's.
-------------------------------------------------------------------------------------------------------
planned journey group competing:
    contains:
        shatterbelt.standing.climb_the_table
        shatterbelt.together.fly_with_friends


-------------------------------------------------------------------------------------------------------
Whether the rankings of Shatterbelt's journeys and use cases are right.

status: open
waiting on: shatterbelt_owner
context: Every journey and use case must be ranked (impact and frequency). There is no usage data for a desktop
  example, so the levels written are the example maintainers' guesses.
-------------------------------------------------------------------------------------------------------
decision rankings:
    governs:
        shatterbelt.flying
        shatterbelt.standing
