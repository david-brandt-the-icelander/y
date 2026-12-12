from standard.time import clock
from standard.wait import forever
from standard.window import window
from shatterbelt.game.piloting import steering.controls, steering.handling
from shatterbelt.game.space import geometry.vector
from shatterbelt.game.state import world.game, world.material, world.rock, world.rock_size, world.summary
from shatterbelt.game.step import stepping.new_game


------------------------------------------------------------------------------------------------------------------------
A game in wave 1 with no rock in it yet: its ship at the centre, no longer guarded, and two more ships waiting.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function flying() returns started:
    mutable game = new_game(7)
    game.ship.guarded := 0.0
    game.wave := 1
    game.wave_due := false
    return started = game


------------------------------------------------------------------------------------------------------------------------
A rock that does not move.

x: Where it is across, as float64.
y: Where it is down, as float64.
size: Its size, as rock_size.

made: The rock, as rock.
------------------------------------------------------------------------------------------------------------------------
function still_rock(x, y, size) returns made:
    return made = rock(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), size: size, made_of: material.stone, hits_left: 1)


------------------------------------------------------------------------------------------------------------------------
Nothing held down.

held: The controls, as controls.
------------------------------------------------------------------------------------------------------------------------
function nothing_held() returns held:
    return held = controls(left: false, right: false, thrust: false, fire: false, blink: false)


-- A launch makes a game from a new seed, and the onlooker its pilot.
test a_launch_makes_a_pilot
        covers launch:
    inject:
            onlooker = acting.given(player.onlooker)
            random = fake random(seed: 7)
    when:
        started = launch()
    then:
        a_new_game = ((started.game.wave == 0) and (started.game.spare == 2))
        seeded = (started.game.seed > 0)
        a_pilot = (started.pilot == acting.given(player.pilot))


-- A game over before it is flown ends at once.
test a_game_already_over_ends
        covers fly > over_already:
    given:
        mutable game = flying()
        game.over := true
    inject:
            pilot = acting.given(player.pilot)
            cockpit = cockpit(window: fake window(frames: [[]]), clock: fake clock(tick: 17ms), forever: fake forever)
    when:
        ended = fly(mutable game) or fail
    then:
        wave_one = (ended == summary(score: 0, wave: 1))
        not_drawn = (cockpit.window.frames_shown() == 0)


-- A window closed as a game starts ends it.
test a_window_closed_at_once_ends_the_game
        covers fly > going > closed:
    given:
        mutable game = flying()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = cockpit(window: fake window(frames: []), clock: fake clock(tick: 17ms), forever: fake forever)
    when:
        ended = fly(mutable game)
    then:
        closed = (ended == result.err(flight_end.window_closed))


-- A window closed after a frame ends the game.
test a_window_closed_later_ends_the_game
        covers fly > going'many > closed:
    given:
        mutable game = flying()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = cockpit(window: fake window(frames: [[]]), clock: fake clock(tick: 17ms), forever: fake forever)
    when:
        ended = fly(mutable game)
    then:
        closed = (ended == result.err(flight_end.window_closed))
        one_frame = (cockpit.window.frames_shown() == 1)


-- The last ship lost in the first frame ends the game, drawn.
test the_last_ship_lost_at_once
        covers fly > going > open:
    given:
        mutable game = flying()
        game.spare := 0
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = cockpit(window: fake window(frames: [[], []]), clock: fake clock(tick: 17ms), forever: fake forever)
    when:
        ended = fly(mutable game) or fail
    then:
        scored = (ended == summary(score: 25, wave: 1))
        one_frame = (cockpit.window.frames_shown() == 1)


-- The last ship lost in the second frame, once its guard runs out, ends the game.
test the_last_ship_lost_later
        covers fly > going'many > open:
    given:
        mutable game = flying()
        game.spare := 0
        game.ship.guarded := 0.02
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = cockpit(window: fake window(frames: [[], [], []]), clock: fake clock(tick: 17ms), forever: fake forever)
    when:
        ended = fly(mutable game) or fail
    then:
        scored = (ended == summary(score: 25, wave: 1))
        two_frames = (cockpit.window.frames_shown() == 2)


-- One step's time exactly makes one step.
test a_step_time_makes_a_step
        covers catch_up > due'2eq:
    given:
        mutable game = new_game(7)
    inject:
            clock = fake clock(tick: 16667us)
    when:
        stepped = catch_up(mutable game, nothing_held(), clock.now(), clock.now())
    then:
        one_step = (game.wave_in == 1.5 - handling.step)


-- A little more than a step's time makes one step, and leaves the rest for the next.
test a_little_more_makes_a_step
        covers catch_up > due'2gt:
    given:
        mutable game = new_game(7)
    inject:
            clock = fake clock(tick: 20ms)
    when:
        stepped = catch_up(mutable game, nothing_held(), clock.now(), clock.now())
    then:
        one_step = (game.wave_in == 1.5 - handling.step)


-- Two steps' time exactly makes two steps.
test two_step_times_make_two_steps
        covers catch_up > due'many'2eq:
    given:
        mutable game = new_game(7)
    inject:
            clock = fake clock(tick: 33334us)
    when:
        stepped = catch_up(mutable game, nothing_held(), clock.now(), clock.now())
    then:
        two_steps = (game.wave_in == (1.5 - handling.step) - handling.step)


-- A slow frame makes as many steps as fit in it.
test a_slow_frame_makes_more_steps
        covers catch_up > due'many'2gt:
    given:
        mutable game = new_game(7)
    inject:
            clock = fake clock(tick: 40ms)
    when:
        stepped = catch_up(mutable game, nothing_held(), clock.now(), clock.now())
    then:
        two_steps = (game.wave_in == (1.5 - handling.step) - handling.step)


-- A game that is over makes no step.
test a_game_over_makes_no_step
        covers catch_up > not_due'1:
    given:
        mutable game = flying()
        game.over := true
        game.wave_due := true
    inject:
            clock = fake clock(tick: 40ms)
    when:
        stepped = catch_up(mutable game, nothing_held(), clock.now(), clock.now())
    then:
        no_step = (game.wave_in == 1.5)


-- Less than a step's time makes no step.
test too_soon_makes_no_step
        covers catch_up > not_due'2:
    given:
        mutable game = new_game(7)
    inject:
            clock = fake clock(tick: 10ms)
    when:
        stepped = catch_up(mutable game, nothing_held(), clock.now(), clock.now())
    then:
        no_step = (game.wave_in == 1.5)
