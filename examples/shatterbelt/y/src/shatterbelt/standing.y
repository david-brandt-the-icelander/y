domain shatterbelt.standing

-------------------------------------------------------------------------------------------------------
How a pilot's scores are kept and compared: the best ten on this computer, and the public table.

cites: browser_game.high_score_table
-------------------------------------------------------------------------------------------------------
domain standing:
    ranking:
        importance: supporting
    journeys:
        beat_my_best


-------------------------------------------------------------------------------------------------------
A player sees the best scores on this computer, flies a game, and finds out whether it made them.

goal: Do better than they did before.
-------------------------------------------------------------------------------------------------------
journey beat_my_best by player.onlooker:
    ranking:
        impact: moderate
        frequency: regular
    stages:
        ------------------------------------------------------------------
        Sees the best ten on the title screen.

        context: At the title screen, before a game.
        touchpoint: The game's window.
        outcome: The player knows the score to beat.
        ------------------------------------------------------------------
        look uses look_up_the_best_ten


        ------------------------------------------------------------------
        Flies a game alone.

        context: At the title screen, knowing the score to beat.
        touchpoint: The game's window and the keyboard.
        outcome: The game is over, with a score and the wave reached.
        ------------------------------------------------------------------
        fly uses journey shatterbelt.flying.fly_alone


        ------------------------------------------------------------------
        Finds out whether the game made the best ten, and where.

        context: The game has just ended.
        touchpoint: The game's window.
        outcome: The score is among the best ten, if it was good enough, and the player sees where.
        ------------------------------------------------------------------
        keep uses keep_a_best_score


-------------------------------------------------------------------------------------------------------
A player sees the best ten scores kept on this computer.

goal: Know the score to beat.
before: The title screen is shown.
after: The best ten, each with its wave, are shown on the title screen, best first.
-------------------------------------------------------------------------------------------------------
use case look_up_the_best_ten by player.onlooker:
    ranking:
        impact: minor
        frequency: regular
    steps:
        -- Reads the kept scores and shows them on the title screen.
        show uses best_ten.show_best

        -- Reads the best ten.
        read by player.onlooker
    alternatives:
        -- The kept scores could not be read: the title screen shows no best ten, and games play as usual.
        show.unreadable = best_ten_error.unreadable


-------------------------------------------------------------------------------------------------------
A pilot whose game has ended finds out whether it made the best ten.

goal: See how the game compares with the best before it.
before: A game is over, with a score and the wave reached.
after: If the score beats the tenth best (or fewer than ten are kept) and is above zero, it is kept with its wave, and
  the best ten are shown with it marked.
-------------------------------------------------------------------------------------------------------
use case keep_a_best_score by player.pilot:
    ranking:
        impact: moderate
        frequency: regular
    steps:
        -- Keeps the score among the best ten, if it is good enough, and shows them.
        keep uses best_ten.keep_score

        -- Sees where the score stands, and presses Space or Enter to go back to the title screen.
        look by player.pilot
    alternatives:
        -- The kept scores could not be read: the score is shown alone, not kept, and the pilot is told why.
        keep.unreadable = best_ten_error.unreadable

        -- The best ten could not be written: the score is shown alone, and the pilot is told it will not be there next
        -- time.
        keep.unwritable = best_ten_error.unwritable


-------------------------------------------------------------------------------------------------------
The best ten scores on this computer, kept between games and between runs.

behaviour: Every game's score, if it is above zero and beats the tenth best, is kept with its wave; the ten best are
  shown on the title screen and after each game.
outcome: A pilot can see the score to beat, and whether they beat it.
constraints: At most ten are kept. A tie places the new score below the older one. Kept on this computer only.
-------------------------------------------------------------------------------------------------------
feature best_ten:
    operations:
        shatterbelt.game.scores.scores.show_best
        shatterbelt.game.scores.scores.keep_score
    capabilities:
        shatterbelt.game.devices.devices.best_ten_store


-------------------------------------------------------------------------------------------------------
The best ten are the ten best games, and they last.

cites: browser_game.high_score_table
-------------------------------------------------------------------------------------------------------
requirement best_ten_kept:
    criteria:
        -- A score above zero is kept when fewer than ten are kept or it beats the tenth best; a score of zero never is.
        good_enough_is_kept

        -- At most ten scores are kept, best first, each with the wave it reached.
        ten_best_first

        -- Scores kept in one run are there in the next.
        lasts_between_runs
    realised by:
        keep_a_best_score
        best_ten


-------------------------------------------------------------------------------------------------------
A player gets their name onto the public table, which anyone can look up.

goal: Be seen to fly better than other pilots.
why: The browser game's public table, checked by replaying every game, is its reason to come back.
needs: The stage `fly` needs a game from a seed the scores service issued, with every change of keys recorded;
  `launch_a_game` starts from a seed of this computer's own, so it needs a planned version too.
cites: browser_game.high_score_table
-------------------------------------------------------------------------------------------------------
planned journey climb_the_table by player.onlooker:
    ranking:
        impact: moderate
        frequency: occasional
    stages:
        ------------------------------------------------------------------
        Flies a game alone, from a seed the scores service issued.

        context: At the title screen, signed in.
        touchpoint: The game's window and the keyboard.
        outcome: The game is over, and its recording is kept.
        ------------------------------------------------------------------
        fly uses journey shatterbelt.flying.fly_alone


        ------------------------------------------------------------------
        Names themselves, and sends the game to be checked.

        context: The score would make the public table.
        touchpoint: The name form over the game's window.
        outcome: The score is on the public table, with its rank among all pilots.
        ------------------------------------------------------------------
        enter uses enter_the_public_table


        ------------------------------------------------------------------
        Shows someone else the table.

        context: Later, or on another device.
        touchpoint: The public scores page.
        outcome: The table, with the player's name on it, for anyone to see.
        ------------------------------------------------------------------
        show uses look_up_the_public_table


-------------------------------------------------------------------------------------------------------
A pilot names themselves, and the scores service replays the game and places it on the public table.

goal: The score is on the public table.
before: A game from a seed the scores service issued is over, and its every change of keys is recorded.
after: The scores service has replayed the game and placed the score, with the pilot's name, on the public table.
-------------------------------------------------------------------------------------------------------
planned use case enter_the_public_table by player.pilot:
    ranking:
        impact: moderate
        frequency: occasional
    steps:
        -- Types a name of up to 12 letters or digits.
        name by player.pilot

        -- Sends the seed, the recording and the name, and shows the rank the scores service gives.
        submit uses public_table.submit_game
    alternatives:
        -- The scores service could not be reached: the score is kept among the best ten only.
        submit.unreachable = submit_error.unreachable

        -- The scores service refused the game (its seed used, or its replay different): the pilot is told.
        submit.refused = submit_error.refused


-------------------------------------------------------------------------------------------------------
Anyone reads the public table.

goal: See who flies best.
before: None.
after: The public table is shown, best first, with each pilot's wave and kind of game.
-------------------------------------------------------------------------------------------------------
planned use case look_up_the_public_table by visitor, player.onlooker, player.pilot:
    ranking:
        impact: minor
        frequency: occasional
    steps:
        -- Opens the public scores page.
        open by visitor

        -- Shows the table.
        show uses public_table.show_table
    alternatives:
        -- The scores service could not be reached: the page says so.
        show.unreachable = table_error.unreachable


-------------------------------------------------------------------------------------------------------
The public table: every game on it was replayed by the scores service from its seed and its keys.

behaviour: The scores service issues each game's seed; at the end the game's recording is sent with the pilot's
  name, replayed, and placed.
outcome: A score on the public table is one that was really flown.
constraints: Each seed is submitted once. A name is up to 12 letters or digits.
-------------------------------------------------------------------------------------------------------
planned feature public_table:
    operations:
        shatterbelt.game.public_scores.public_scores.submit_game
        shatterbelt.game.public_scores.public_scores.show_table
    capabilities:
        shatterbelt.game.devices.devices.scores_connection


-------------------------------------------------------------------------------------------------------
How a pilot on the desktop proves to the scores service who they are.

status: open
waiting on: shatterbelt_owner
context: The scores service answers only players signed in to icelander.net with the role games:play, by a session
  cookie a browser holds (scores_service cannot signed_out_submissions). A desktop program holds no such cookie, and
  Y's standard library has no way to sign in yet.
options: A sign-in for desktop programs at icelander.net; a separate desktop table; no public table for the desktop.
-------------------------------------------------------------------------------------------------------
decision desktop_sign_in:
    blocks:
        planned climb_the_table
        planned enter_the_public_table
