module shatterbelt.game.devices

from standard.store import record_failure, store, store_error
from standard.time import clock, duration, instant
from standard.wait import forever
from standard.window import key, window
from shatterbelt.game.drawing import drawing.draw_game, drawing.draw_standing, drawing.draw_title, drawing.pressed_go
from shatterbelt.game.ranking import ranking.kept_score
from shatterbelt.game.state import world.game, world.summary


-- The window a pilot flies in, and the best ten as this computer keeps them.
public facet devices:
    -- How long a step of the game is, as the clock counts it: 1/60 s, to the microsecond.
    constants pacing:
        step_time is duration = 16667us


    -- Why the best ten could not be used.
    type best_ten_error:
        case unreadable(failure is record_failure)
        case unwritable(error is store_error)


    ------------------------------------------------------------------------------------------------------------------------
    The game's window, narrowed to what Shatterbelt needs: drawing a frame, reading the keys, and waiting for the next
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
            return held = me.window.keys_held()


        ----------------------------------------------------------------------------------------------------------------
        Gives the time now, to pace the steps by.

        now: The time now, as instant.
        ----------------------------------------------------------------------------------------------------------------
        operation now(me) returns now:
            return now = me.clock.now()


        ----------------------------------------------------------------------------------------------------------------
        Draws one frame of a game, and waits for the window to show it.

        game: The game to draw, as game.
        ----------------------------------------------------------------------------------------------------------------
        operation show(me, game):
            inject(window = me.window, forever = me.forever):
                draw_game(game)

                region frame_shown is forever because "a hidden window shows no frames, and the game waits until it is shown":
                    window.next_frame()


        ----------------------------------------------------------------------------------------------------------------
        Tells whether the player has closed the window.

        closed: Whether the window was closed, as boolean.
        ----------------------------------------------------------------------------------------------------------------
        operation closed(me) returns closed:
            return closed = me.window.close_requested()


        ----------------------------------------------------------------------------------------------------------------
        Shows the title screen, with how to play and the best ten, until the player presses Space or Enter, or closes
        the window.

        best: The best ten, best first, as list<element_type=kept_score>.

        asked: Whether the player asked for a game; false when the window was closed, as boolean.
        ----------------------------------------------------------------------------------------------------------------
        operation title(me, best) returns asked:
            inject(window = me.window, forever = me.forever):
                while waiting = (not window.close_requested()):
                    if starting = pressed_go(window.keys_pressed()):
                        return asked = true
                    else idle:
                        draw_title(best)

                        region frame_shown is forever because "a hidden window shows no frames, and the title waits until it is shown":
                            window.next_frame()
                else closed_at_once
                return asked = false


        ----------------------------------------------------------------------------------------------------------------
        Shows how a game ended, and where its score stands among the best ten, until the player presses Space or
        Enter, or closes the window.

        ended: What the game ended with, as summary.
        best: The best ten to show, best first, as list<element_type=kept_score>.
        place: Where the game's score is among them, if it is, as optional<value_type=uint32>.
        warning: What went wrong keeping the score, or nothing, as string.

        open: Whether the window is still open, as boolean.
        ----------------------------------------------------------------------------------------------------------------
        operation after(me, ended, best, place, warning) returns open:
            inject(window = me.window, forever = me.forever):
                while waiting = (not window.close_requested()):
                    if going_on = pressed_go(window.keys_pressed()):
                        return open = true
                    else idle:
                        draw_standing(ended, best, place, warning)

                        region frame_shown is forever because "a hidden window shows no frames, and the scores wait until they are shown":
                            window.next_frame()
                else closed_at_once
                return open = false


    ------------------------------------------------------------------------------------------------------------------------
    The best ten as this computer keeps them, and nothing else that is stored.

    kept: The stored scores, as store<schema_type=kept_score>.
    ------------------------------------------------------------------------------------------------------------------------
    capability best_ten_store:
        kept is store<schema_type=kept_score>


        ----------------------------------------------------------------------------------------------------------------
        Reads the kept scores, best first.

        scores: The kept scores, as list<element_type=kept_score>.

        fails best_ten_error.unreadable: A kept score could not be read.
        ----------------------------------------------------------------------------------------------------------------
        operation read(me) returns scores fails best_ten_error:
            mutable found = list.new()

            for record in me.kept.read_all():
                conditional stored = record:
                    condition stored.readable = (stored == result.ok):
                        found.push(stored.value)
                    else stored.unreadable:
                        fail best_ten_error.unreadable(failure: stored.failure)
            else nothing_kept
            return scores = found.sorted()


        ----------------------------------------------------------------------------------------------------------------
        Keeps these scores, each under its place, and saves them.

        scores: The scores to keep, best first, as list<element_type=kept_score>.

        fails best_ten_error.unwritable: The scores could not be saved.
        ----------------------------------------------------------------------------------------------------------------
        operation write(me, scores) fails best_ten_error:
            for one in scores:
                me.kept.put(one)
            else none_to_keep

            conditional saved = me.kept.save():
                condition saved.done = (saved == result.ok):
                    return
                else saved.failed:
                    fail best_ten_error.unwritable(error: saved.failure())
