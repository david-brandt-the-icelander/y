module shatterbelt.game

from standard.random import random
from standard.store import store, store_error
from standard.time import clock, instant
from standard.wait import forever
from standard.window import key, window


-- The window a pilot flies in: what draws the field and reads the keys.
public facet devices:
    ------------------------------------------------------------------------------------------------------------------------
    The game's window, narrowed to what a game needs: drawing a frame, reading the keys held, and waiting for the next
    frame.

    window: Where the game is drawn and the keys are read, as window.
    clock: What paces the steps, as clock.
    forever: The right to wait for the next frame as long as it takes, as forever.
    ------------------------------------------------------------------------------------------------------------------------
    capability cockpit:
        window is window
        clock is clock
        forever is forever


        ----------------------------------------------------------------------------------------------------------------
        Gives the keys held down now, of those a game reads: the arrows, W, A, S and D, Space and Enter.

        held: The keys held, as list<element_type=key>.
        ----------------------------------------------------------------------------------------------------------------
        operation keys_held(me) returns held:
            fail not_implemented


        ----------------------------------------------------------------------------------------------------------------
        Gives the time now, to pace the steps by.

        now: The time now, as instant.
        ----------------------------------------------------------------------------------------------------------------
        operation now(me) returns now:
            fail not_implemented


        ----------------------------------------------------------------------------------------------------------------
        Draws one frame of a game, and waits for the window to show it.

        game: The game to draw, as game.
        ----------------------------------------------------------------------------------------------------------------
        operation show(me, game):
            fail not_implemented


        ----------------------------------------------------------------------------------------------------------------
        Tells whether the player has closed the window.

        closed: Whether the window was closed, as boolean.
        ----------------------------------------------------------------------------------------------------------------
        operation closed(me) returns closed:
            fail not_implemented


    ------------------------------------------------------------------------------------------------------------------------
    The best ten as this computer keeps them, and nothing else that is stored.

    kept: The stored scores, as store<schema_type=kept_score>.
    ------------------------------------------------------------------------------------------------------------------------
    capability best_ten_store:
        kept is store<schema_type=kept_score>


        ----------------------------------------------------------------------------------------------------------------
        Reads the kept scores, best first.

        scores: The kept scores, as list<element_type=kept_score>.

        fails store_error: The scores could not be read.
        ----------------------------------------------------------------------------------------------------------------
        operation read(me) returns scores fails store_error:
            fail not_implemented


        ----------------------------------------------------------------------------------------------------------------
        Replaces the kept scores with these.

        scores: The scores to keep, best first, as list<element_type=kept_score>.

        fails store_error: The scores could not be written.
        ----------------------------------------------------------------------------------------------------------------
        operation write(me, scores) fails store_error:
            fail not_implemented


-- Flying one game alone.
public facet flight:
    -- What a game ended with.
    structure summary:
        -- The points scored.
        score is uint32

        -- The wave the game reached.
        wave is uint32


    -- Why a game ended before its last ship was lost.
    type flight_end:
        case window_closed


    -- A game in progress.
    structure game:
        -- The seed the game started from.
        seed is uint64


    -- A game just started, and the player who now flies it.
    structure launched:
        -- The new game.
        game is game

        -- The player, now its pilot.
        pilot is acting<role=player.pilot>


    ------------------------------------------------------------------------------------------------------------------------
    Starts a game alone, from a new seed: wave 1 comes 1.5 s later, with three ships and no score.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    random: Where the seed comes from, as random.

    started: The new game and its pilot, as launched.
    ------------------------------------------------------------------------------------------------------------------------
    function launch(injected onlooker, injected random) returns started:
        fail not_implemented


    ------------------------------------------------------------------------------------------------------------------------
    Flies a game, a step of 1/60 s at a time, each step drawn, until every ship is lost.

    game: The game, which changes, as game.
    pilot: The player flying it, as acting<role=player.pilot>.
    cockpit: Where it is drawn and the keys are read, as cockpit.

    ended: What the game ended with, as summary.

    fails flight_end.window_closed: The window was closed during the game.
    ------------------------------------------------------------------------------------------------------------------------
    function fly(mutable game, injected pilot, injected cockpit) returns ended fails flight_end:
        fail not_implemented


-- The best ten, as this computer keeps them.
public facet scores:
    -- A score as kept, version 1.
    schema kept_score v1:
        key place is uint32
        score is uint32
        wave is uint32


    -- Why the best ten could not be used.
    type best_ten_error:
        case unreadable(error is store_error)
        case unwritable(error is store_error)


    -- The best ten after a game, and where the game's score is among them.
    structure standing:
        -- The best ten, best first.
        best is list<element_type=kept_score>

        -- Where the game's score is among them, if it was kept.
        place is optional<value_type=uint32>


    ------------------------------------------------------------------------------------------------------------------------
    Reads the best ten, best first, to show on the title screen.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    store: The kept scores, as best_ten_store.

    best: The best ten, best first, as list<element_type=kept_score>.

    fails best_ten_error.unreadable: The kept scores could not be read.
    ------------------------------------------------------------------------------------------------------------------------
    function show_best(injected onlooker, injected store) returns best fails best_ten_error:
        fail not_implemented


    ------------------------------------------------------------------------------------------------------------------------
    Keeps a game's score among the best ten, if it is above zero and beats the tenth best, and gives the best ten with
    its place among them.

    ended: What the game ended with, as summary.
    pilot: The player whose game it was, as acting<role=player.pilot>.
    store: The kept scores, as best_ten_store.

    after: The best ten after the game, and the score's place among them, as standing.
    changes: The kept scores, when the game's score is good enough.

    fails best_ten_error.unreadable: The kept scores could not be read.
    fails best_ten_error.unwritable: The best ten could not be written.
    ------------------------------------------------------------------------------------------------------------------------
    function keep_score(ended, injected pilot, injected store) returns after fails best_ten_error:
        fail not_implemented
