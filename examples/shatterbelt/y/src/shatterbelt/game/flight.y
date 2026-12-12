module shatterbelt.game.flight

from standard.random import random
from standard.time import instant
from shatterbelt.game.devices import devices.cockpit, devices.pacing
from shatterbelt.game.piloting import steering.controls, steering.controls_from
from shatterbelt.game.state import world.game, world.summary
from shatterbelt.game.step import stepping.advance, stepping.new_game


-- Flying one game alone.
public facet flight:
    -- A game just started, and the player who now flies it.
    structure launched:
        -- The new game.
        game is game

        -- The player, now its pilot.
        pilot is acting<role=player.pilot>


    -- Why a game ended before its last ship was lost.
    type flight_end:
        case window_closed


    ------------------------------------------------------------------------------------------------------------------------
    Starts a game alone, from a new seed: wave 1 comes 1.5 s later, with three ships and no score.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    random: Where the seed comes from, as random.

    started: The new game and its pilot, as launched.
    ------------------------------------------------------------------------------------------------------------------------
    function launch(injected onlooker, injected random) returns started:
        seed = random.index_below(2147483646).to_uint64() + 1
        return started = launched(game: new_game(seed), pilot: onlooker.turned_into(player.pilot))


    ------------------------------------------------------------------------------------------------------------------------
    Flies a game, a step of 1/60 s at a time, each step drawn, until every ship is lost.

    game: The game, which changes, as game.

    pilot: The player flying it, as acting<role=player.pilot>.
    cockpit: Where it is drawn and the keys are read, as cockpit.

    ended: What the game ended with, as summary.

    fails flight_end.window_closed: The window was closed during the game.
    ------------------------------------------------------------------------------------------------------------------------
    function fly(mutable game, injected pilot, injected cockpit) returns ended fails flight_end:
        mutable last_step = cockpit.now()

        while going = (not game.over):
            if closed = cockpit.closed():
                fail flight_end.window_closed
            else open:
                held = controls_from(cockpit.keys_held())
                last_step := catch_up(mutable game, held, last_step, cockpit.now())
                cockpit.show(game)
        else over_already
        return ended = summary(score: game.score, wave: game.wave)


    ------------------------------------------------------------------------------------------------------------------------
    Moves a game on one step for each step time that has passed since its last step, so that a slow frame does not
    slow the game.

    game: The game, which changes, as game.
    held: What the pilot holds down, as controls.
    last_step: When the game last stepped, as instant.
    now: The time now, as instant.

    stepped: When the game last stepped once it has caught up, as instant.
    ------------------------------------------------------------------------------------------------------------------------
    function catch_up(mutable game, held, last_step, now) returns stepped:
        mutable step = last_step

        while due = ((not game.over) and (now - step >= pacing.step_time)):
            advance(mutable game, held)
            step := step + pacing.step_time
        else not_due
        return stepped = step
