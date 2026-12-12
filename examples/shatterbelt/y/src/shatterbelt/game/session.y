module shatterbelt.game.session

from standard.random import random
from shatterbelt.game.devices import devices.best_ten_error, devices.best_ten_store, devices.cockpit
from shatterbelt.game.flight import flight.fly, flight.launch
from shatterbelt.game.ranking import ranking.kept_score
from shatterbelt.game.scores import scores.keep_score, scores.show_best
from shatterbelt.game.state import world.summary


-- Playing in a window: the title screen, a game, and its score, one after another until the window is closed. What
-- strings the use cases together at the touchpoint; `main` calls it.
public facet session:
    ------------------------------------------------------------------------------------------------------------------------
    Plays Shatterbelt in a window, one game after another, until the window is closed.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    cockpit: Where the games are drawn and the keys are read, as cockpit.
    store: The kept scores, as best_ten_store.
    random: Where each game's seed comes from, as random.
    ------------------------------------------------------------------------------------------------------------------------
    function play(injected onlooker, injected cockpit, injected store, injected random):
        mutable open = true

        while again = open:
            open := one_round()


    ------------------------------------------------------------------------------------------------------------------------
    The title screen, and a game if the player asks for one.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    cockpit: Where the game is drawn and the keys are read, as cockpit.
    store: The kept scores, as best_ten_store.
    random: Where the game's seed comes from, as random.

    open: Whether the window is still open, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function one_round(injected onlooker, injected cockpit, injected store, injected random) returns open:
        best = best_or_nothing()

        if asked = cockpit.title(best):
            return open = one_game()
        else closed:
            return open = false


    ------------------------------------------------------------------------------------------------------------------------
    The best ten for the title screen; none when they could not be read, and games play as usual.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    store: The kept scores, as best_ten_store.

    best: The best ten, best first, as list<element_type=kept_score>.
    ------------------------------------------------------------------------------------------------------------------------
    function best_or_nothing(injected onlooker, injected store) returns best:
        conditional read = show_best():
            condition read.shown = (read == result.ok):
                return best = read.value
            else read.unreadable:
                return best = []


    ------------------------------------------------------------------------------------------------------------------------
    Launches a game, flies it, and keeps its score.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    cockpit: Where the game is drawn and the keys are read, as cockpit.
    store: The kept scores, as best_ten_store.
    random: Where the game's seed comes from, as random.

    open: Whether the window is still open, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function one_game(injected onlooker, injected cockpit, injected store, injected random) returns open:
        started = launch()
        mutable game = started.game
        pilot = started.pilot

        inject(pilot = pilot):
            conditional flown = fly(mutable game):
                condition flown.over = (flown == result.ok):
                    return open = afterwards(flown.value)
                else flown.closed:
                    return open = false


    ------------------------------------------------------------------------------------------------------------------------
    Keeps a game's score, and shows where it stands; when the best ten could not be read or written, the score is
    shown alone, and the pilot is told why.

    ended: What the game ended with, as summary.

    pilot: The player whose game it was, as acting<role=player.pilot>.
    cockpit: Where the scores are drawn, as cockpit.
    store: The kept scores, as best_ten_store.

    open: Whether the window is still open, as boolean.
    ------------------------------------------------------------------------------------------------------------------------
    function afterwards(ended, injected pilot, injected cockpit, injected store) returns open:
        conditional kept = keep_score(ended):
            condition kept.done = (kept == result.ok):
                return open = cockpit.after(ended, kept.value.best, kept.value.place, "")
            else kept.failed:
                return open = cockpit.after(ended, [], optional.none, complaint(kept.failure()))


    ------------------------------------------------------------------------------------------------------------------------
    What the pilot is told when the best ten could not be used.

    error: Why, as best_ten_error.

    said: The line to show, as string.
    ------------------------------------------------------------------------------------------------------------------------
    function complaint(error) returns said:
        conditional why = error:
            condition why.unreadable = (why == best_ten_error.unreadable):
                return said = "The best ten could not be read, so your score was not kept."
            else why.unwritable:
                return said = "The best ten could not be saved, so your score will not be there next time."
