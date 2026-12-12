domain shatterbelt.together

-------------------------------------------------------------------------------------------------------
Flying with friends, each on their own computer, together or against each other.

why: The browser game lets up to nine pilots fly one game, in co-op or versus, through the games hub.
cites: browser_game.playing_online
-------------------------------------------------------------------------------------------------------
planned domain together:
    ranking:
        importance: supporting
    journeys:
        fly_with_friends


-------------------------------------------------------------------------------------------------------
Friends meet in the games hub's lobby, fly one game together, and see how each did.

goal: Fly with friends, and see who did best.
why: The browser game's multiplayer, each pilot on their own computer.
cites: browser_game.playing_online
-------------------------------------------------------------------------------------------------------
planned journey fly_with_friends by player.onlooker:
    ranking:
        impact: major
        frequency: occasional
    stages:
        ------------------------------------------------------------------
        Meets friends in the lobby, and waits for the game to start.

        context: Friends have agreed to play.
        touchpoint: The games hub's multiplayer page, away from this program.
        outcome: The lobby has started a match, with every pilot in their place.
        ------------------------------------------------------------------
        meet by player.onlooker


        ------------------------------------------------------------------
        Joins the match.

        context: The lobby has opened the match.
        touchpoint: The game's window.
        outcome: Every pilot's program is connected, and the game has started on all of them.
        ------------------------------------------------------------------
        join uses join_a_match


        ------------------------------------------------------------------
        Flies, until every pilot is out of ships.

        context: In the belt with the others, in co-op or versus.
        touchpoint: The game's window and the keyboard.
        outcome: The game is over on every program, with each pilot's score.
        ------------------------------------------------------------------
        fly uses fly_a_match


-------------------------------------------------------------------------------------------------------
A player joins the match the lobby started.

goal: Every pilot's program is in the same game.
before: The lobby has started a match, and this player is in it.
after: Every pilot's program has the same seed, the same pilots and the same input delay, and the game has started.
-------------------------------------------------------------------------------------------------------
planned use case join_a_match by player.onlooker:
    ranking:
        impact: major
        frequency: occasional
    steps:
        -- Connects to the match's relay, and waits up to 15 s for every pilot.
        connect uses match_flight.join

        -- The lowest place starts the game, with a seed, and every program starts it.
        start uses match_flight.start
    alternatives:
        -- The relay refused the match, or could not be reached: the player is told, and goes back to the title screen.
        connect.refused = join_error.refused

        -- Nobody else came within 15 s: the player is told, and goes back to the title screen.
        connect.alone = join_error.alone

        -- The start never came: the player is told, and goes back to the title screen.
        start.never_came = start_error.never_came


-------------------------------------------------------------------------------------------------------
A pilot flies one game with others, each on their own computer.

goal: Break rock with the others, or beat them, until everyone is out of ships.
before: A match has started on every pilot's program.
after: The game is over on every program, the same on each.
-------------------------------------------------------------------------------------------------------
planned use case fly_a_match by player.pilot:
    ranking:
        impact: major
        frequency: occasional
    steps:
        -- Turns, thrusts and fires with the keyboard.
        steer by player.pilot

        -- Sends this pilot's keys a few steps ahead, and steps the game only with every pilot's keys for that step.
        play uses match_flight.fly
    alternatives:
        -- The programs' games differ: the game ends on every program, and each says so.
        play.out_of_step = match_end.out_of_step

        -- The pilot left (Escape twice), or the connection was lost: the game goes on for the others, with this
        -- pilot's ship idle.
        play.left = match_end.left


-------------------------------------------------------------------------------------------------------
One game flown by up to nine pilots, each on their own computer, in lockstep.

behaviour: Every program runs the whole game; each sends only its own pilot's keys, a few steps ahead, and steps only
  with every pilot's keys; every 120 steps they compare fingerprints of their games.
outcome: Every pilot sees the same game, as if they shared one screen.
constraints: Up to nine pilots. Ships that touch are both lost. In co-op shots pass through ships; in versus they do
  not, and a takedown is worth 500.
-------------------------------------------------------------------------------------------------------
planned feature match_flight turns player.onlooker into player.pilot:
    operations:
        shatterbelt.game.matches.matches.join
        shatterbelt.game.matches.matches.start
        shatterbelt.game.matches.matches.fly
    capabilities:
        shatterbelt.game.devices.devices.cockpit
        shatterbelt.game.devices.devices.match_connection


-------------------------------------------------------------------------------------------------------
How a desktop program reaches the games hub's relay.

status: open
waiting on: shatterbelt_owner
context: The relay is a WebSocket per match, which lets in only players signed in to icelander.net whom the lobby put
  in the match (games_hub cannot signed_out_matches). Y's standard library has http but no socket capability, and a
  desktop program cannot sign in (shatterbelt.standing.desktop_sign_in).
options: A socket capability in Y's standard library; a relay reached over http; flying with friends left to the
  browser game.
-------------------------------------------------------------------------------------------------------
decision match_transport:
    blocks:
        planned fly_with_friends
        planned join_a_match
