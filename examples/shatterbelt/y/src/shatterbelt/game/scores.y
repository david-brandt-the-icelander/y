module shatterbelt.game.scores

from shatterbelt.game.devices import devices.best_ten_error, devices.best_ten_store
from shatterbelt.game.ranking import ranking.kept_score, ranking.placed, ranking.standing
from shatterbelt.game.state import world.summary


-- The best ten, as this computer keeps them.
public facet scores:
    ------------------------------------------------------------------------------------------------------------------------
    Reads the best ten, best first, to show on the title screen.

    onlooker: The player, at the title screen, as acting<role=player.onlooker>.
    store: The kept scores, as best_ten_store.

    best: The best ten, best first, as list<element_type=kept_score>.

    fails best_ten_error.unreadable: A kept score could not be read.
    ------------------------------------------------------------------------------------------------------------------------
    function show_best(injected onlooker, injected store) returns best fails best_ten_error:
        return best = store.read() or fail


    ------------------------------------------------------------------------------------------------------------------------
    Keeps a game's score among the best ten, if it is above zero and beats the tenth best, and gives the best ten with
    its place among them.

    ended: What the game ended with, as summary.

    pilot: The player whose game it was, as acting<role=player.pilot>.
    store: The kept scores, as best_ten_store.

    after: The best ten after the game, and the score's place among them, as standing.

    changes: The kept scores, when the game's score is good enough.

    fails best_ten_error.unreadable: A kept score could not be read.
    fails best_ten_error.unwritable: The best ten could not be written.
    ------------------------------------------------------------------------------------------------------------------------
    function keep_score(ended, injected pilot, injected store) returns after fails best_ten_error:
        best = store.read() or fail
        now = placed(best, ended)

        if improved = (now.place != optional.none):
            store.write(now.best) or fail
            return after = now
        else unchanged:
            return after = now
