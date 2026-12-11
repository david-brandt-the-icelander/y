domain shatterbelt.flying

-------------------------------------------------------------------------------------------------------
Flying a ship through the belt: the rules of the game, and playing one.

cites: browser_game.how_to_play, browser_game.points
-------------------------------------------------------------------------------------------------------
domain flying:
    ranking:
        importance: core
    journeys:
        fly_alone


-------------------------------------------------------------------------------------------------------
A player launches a game alone and flies it until every ship is lost.

goal: Break as much rock as they can before the last ship goes.
-------------------------------------------------------------------------------------------------------
journey fly_alone by player.onlooker:
    ranking:
        impact: major
        frequency: regular
    stages:
        ------------------------------------------------------------------
        Launches a game.

        context: At the title screen, which shows how to play.
        touchpoint: The game's window.
        outcome: A game has started in wave 1 with three ships, and the player is its pilot.
        ------------------------------------------------------------------
        launch uses launch_a_game


        ------------------------------------------------------------------
        Flies, wave after wave, until every ship is lost.

        context: In the belt, with rock drifting at the ship.
        touchpoint: The game's window and the keyboard.
        outcome: The game is over, with a score and the wave reached.
        ------------------------------------------------------------------
        fly uses fly_a_game


-------------------------------------------------------------------------------------------------------
A player starts a game alone, from the title screen.

goal: A game starts.
before: The title screen is shown.
after: A new game is in wave 1, with three ships and no score, and the player is its pilot.
-------------------------------------------------------------------------------------------------------
use case launch_a_game by player.onlooker:
    ranking:
        impact: major
        frequency: regular
    steps:
        -- Presses Space or Enter.
        ask by player.onlooker

        -- Starts a game from a new seed.
        start uses solo_flight.launch


-------------------------------------------------------------------------------------------------------
A pilot flies a game until every ship is lost.

goal: Break as much rock as possible before the last ship is lost.
before: A game is in progress, and the player is its pilot.
after: The game is over, and its score and the wave reached are shown.
-------------------------------------------------------------------------------------------------------
use case fly_a_game by player.pilot:
    ranking:
        impact: major
        frequency: regular
    steps:
        -- Turns, thrusts and fires with the keyboard, for as long as the game lasts.
        steer by player.pilot

        -- Moves the game on in steps of 1/60 s, drawing each, until every ship is lost.
        play uses solo_flight.fly
    alternatives:
        -- The window was closed during the game: play ends, and no score is kept.
        play.closed = flight_end.window_closed


-------------------------------------------------------------------------------------------------------
Flying alone: one ship, the keyboard, and a belt of rock that comes back harder each wave.

behaviour: A game starts from a seed and moves on in fixed steps of 1/60 s, each step taking the keys held; the field
  wraps at every edge.
outcome: The pilot sees every shot, every broken rock and every lost ship as it happens, and ends with a score and the
  wave reached.
constraints: One pilot. The same seed and the same keys, step by step, give the same game.
-------------------------------------------------------------------------------------------------------
feature solo_flight turns player.onlooker into player.pilot:
    operations:
        shatterbelt.game.flight.launch
        shatterbelt.game.flight.fly
    capabilities:
        shatterbelt.game.devices.cockpit
        random


-------------------------------------------------------------------------------------------------------
The ship goes where the pilot sends it, and so does everything else, across edges that wrap.

rationale: Turn, thrust, shoot and wrap are the genre's controls, and the browser game's.
cites: browser_game.how_to_play, browser_game.controls
-------------------------------------------------------------------------------------------------------
requirement ship_handling:
    criteria:
        -- Left and Right (or A and D) turn the ship, at 4.4 radians a second.
        turns

        -- Up (or W) thrusts the ship forward, at 340 pixels a second squared, to at most 430 pixels a second; without
        -- thrust it slows, its speed multiplied by e^(-0.6), about 0.55, each second.
        thrusts

        -- Space fires a shot forward at 640 pixels a second, which lasts 0.95 s; a fresh press fires at most every
        -- 0.1 s, holding fires every 0.24 s, and one ship has at most five shots in flight.
        fires

        -- The field is 1280 × 800 pixels; a ship, a shot or a rock that leaves it at one edge comes back at the
        -- opposite one.
        wraps_at_every_edge
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
Rock breaks into smaller rock, and the smallest breaks into nothing.

cites: browser_game.how_to_play
-------------------------------------------------------------------------------------------------------
requirement breaking_rock:
    criteria:
        -- A shot that hits a large rock breaks it into two medium ones.
        large_into_two_medium

        -- A shot that hits a medium rock breaks it into two small ones.
        medium_into_two_small

        -- A shot that hits a small rock destroys it.
        small_is_destroyed

        -- A shot that hits a rock is used up.
        shot_is_spent
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
The belt comes in waves, each with more rock than the last.

cites: browser_game.how_to_play, browser_engine.waves
-------------------------------------------------------------------------------------------------------
requirement waves:
    criteria:
        -- Wave 1 starts 1.5 s after launch, with four large rocks.
        first_wave

        -- Each wave has one more large rock than the last, up to fourteen.
        one_more_each_wave

        -- Rocks appear at the edges of the field, never within 240 pixels of the ship.
        clear_of_the_ship

        -- When no rock is left, the next wave starts 2.5 s later.
        cleared_wave_brings_the_next
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
A pilot has three ships, earns more, and loses one to every rock it touches.

cites: browser_game.how_to_play
-------------------------------------------------------------------------------------------------------
requirement ships_and_lives:
    criteria:
        -- A game starts with three ships.
        three_ships

        -- A rock that touches the ship destroys it, and breaks as if shot.
        rock_destroys_the_ship

        -- A destroyed ship comes back 2 s later, at the centre, if a ship is left.
        comes_back

        -- A new ship blinks, and for 3 s nothing can hurt it.
        new_ship_is_guarded

        -- Every 10,000 points earn another ship.
        another_ship_every_ten_thousand

        -- The game is over when the last ship is lost.
        over_when_out_of_ships
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
What stone rock is worth.

cites: browser_game.points
-------------------------------------------------------------------------------------------------------
requirement points:
    criteria:
        -- A large stone rock is worth 25 points, a medium one 60 and a small one 120.
        stone
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
A game is decided by its seed and the keys held at each step, and nothing else.

rationale: A game that can be replayed exactly can be checked by a server, as the browser game's table checks every
  submitted game.
cites: browser_game.high_score_table
-------------------------------------------------------------------------------------------------------
requirement replayable:
    criteria:
        -- Two games from the same seed, given the same keys at every step, are the same at every step.
        same_seed_same_game

        -- The rules use only addition, subtraction, multiplication, division and square roots of float64, and draw
        -- random numbers only from the game's own seeded generator.
        portable_arithmetic
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
Each step of a game is computed well within the frame it is drawn in.
-------------------------------------------------------------------------------------------------------
quality requirement steady_steps:
    applies to:
        shatterbelt.game.flight.fly
    bounds:
        within: 4ms


-------------------------------------------------------------------------------------------------------
Crystal rock: worth more, and sometimes leaves a pod.

why: The browser game's second kind of rock.
cites: browser_game.how_to_play, browser_engine.rocks
-------------------------------------------------------------------------------------------------------
planned requirement crystal_rocks:
    criteria:
        -- About one rock in six (18%) is crystal, drawn blue.
        how_often

        -- A crystal rock breaks into three, not two.
        splits_in_three

        -- A crystal rock is worth double what stone of its size is worth.
        worth_double
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
Iron rock: takes two hits, and is worth triple.

why: The browser game's third kind of rock, from wave 3.
cites: browser_game.how_to_play, browser_engine.rocks
-------------------------------------------------------------------------------------------------------
planned requirement iron_rocks:
    criteria:
        -- Iron rock appears from wave 3, more of it each wave.
        from_wave_three

        -- An iron rock takes two hits to break.
        two_hits

        -- An iron rock is worth triple what stone of its size is worth.
        worth_triple
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
Pods: rapid fire, spread shot, or a shield.

why: What a broken crystal rock may leave behind.
cites: browser_game.how_to_play, browser_engine.pods
-------------------------------------------------------------------------------------------------------
planned requirement pods:
    criteria:
        -- A broken crystal piece leaves a pod one time in four or five (22%); a pod drifts and lasts 9 s.
        dropped_by_crystal

        -- Flying into a pod collects it.
        collected_by_touch

        -- Rapid fire shoots every 0.075 s with up to eight shots in flight, for 10 s.
        rapid_fire

        -- Spread shot fires three shots at once, 0.2 radians apart, for 10 s.
        spread_shot

        -- A shield takes one hit in place of the ship.
        shield
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
Drones cross the field and shoot.

why: The browser game's enemies that shoot back.
cites: browser_game.how_to_play, browser_engine.drones
-------------------------------------------------------------------------------------------------------
planned requirement drones:
    criteria:
        -- The large drone crosses the field and fires in any direction, and is worth 250.
        large_drone

        -- From wave 3, the small hunter aims at the ship, and is worth 700.
        hunter
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
Blink: a jump ahead that nothing can hurt.

why: The browser game's way out of a tight spot.
cites: browser_game.how_to_play, browser_engine.blink
-------------------------------------------------------------------------------------------------------
planned requirement blink:
    criteria:
        -- Down (or S) jumps the ship 230 pixels ahead.
        jumps_ahead

        -- For 0.5 s after a blink, nothing can hurt the ship.
        guarded

        -- A blink recharges in 3 s, and a bar shows when it is ready.
        recharges
    realised by:
        solo_flight


-------------------------------------------------------------------------------------------------------
Streaks: hits in quick succession multiply what they are worth.

why: The browser game's reward for keeping up the pace.
cites: browser_game.how_to_play, browser_engine.streaks
-------------------------------------------------------------------------------------------------------
planned requirement streaks:
    criteria:
        -- A hit within 1.6 s of the last adds to the streak; a longer gap ends it.
        keeps_going

        -- Every five hits in a streak raise the multiplier by one, up to ×4.
        multiplier
    realised by:
        solo_flight
