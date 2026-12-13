------------------------------------------------------------------------------------------------------------------------
A game in wave 1 with no rock in it yet: its ship at the centre, still and pointing up, no longer guarded, and two more
ships waiting.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function in_flight() returns started:
    mutable game = new_game(7)
    game.ship.guarded := 0.0
    game.wave := 1
    game.wave_due := false
    return started = game


------------------------------------------------------------------------------------------------------------------------
A rock that drifts.

x: Where it is across, as float64.
y: Where it is down, as float64.
speed_x: How fast it drifts across, in pixels a second, as float64.
speed_y: How fast it drifts down, in pixels a second, as float64.
size: Its size, as rock_size.

made: The rock, as rock.
------------------------------------------------------------------------------------------------------------------------
function drifting_rock(x, y, speed_x, speed_y, size) returns made:
    return made = rock(at: vector(x: x, y: y), velocity: vector(x: speed_x, y: speed_y), size: size, made_of: material.stone, hits_left: 1)


------------------------------------------------------------------------------------------------------------------------
A rock that stays where it is.

x: Where it is across, as float64.
y: Where it is down, as float64.
size: Its size, as rock_size.

made: The rock, as rock.
------------------------------------------------------------------------------------------------------------------------
function resting_rock(x, y, size) returns made:
    return made = rock(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), size: size, made_of: material.stone, hits_left: 1)


------------------------------------------------------------------------------------------------------------------------
A shot that stays where it is, with half a second left.

x: Where it is across, as float64.
y: Where it is down, as float64.

made: The shot, as shot.
------------------------------------------------------------------------------------------------------------------------
function resting_shot(x, y) returns made:
    return made = shot(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), left: 0.5)


------------------------------------------------------------------------------------------------------------------------
Frames that each hold the same keys down.

keys: The keys held, as list<element_type=key>.
count: How many frames, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function holding(keys, count) returns frames:
    return frames = list.repeated(frame(keys: keys), count)


------------------------------------------------------------------------------------------------------------------------
Frames that hold Up and Space, then a frame with nothing held, then one that presses Space: a game flown, then the
scores shown until the player goes on.

count: How many frames hold Up and Space, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function flown_then_going_on(count) returns frames:
    mutable out = holding([key.up, key.space], count)
    out.push(frame())
    out.push(frame(keys: [key.space]))
    return frames = out


------------------------------------------------------------------------------------------------------------------------
Frames that press Space and let it go, one frame each, over and over.

count: How many presses, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function tapping(count) returns frames:
    mutable out = list.new()

    while more = (out.count() < count * 2):
        out.push(frame(keys: [key.space]))
        out.push(frame())
    else done:
        pass
    return frames = out


------------------------------------------------------------------------------------------------------------------------
Small rocks in a line up the middle of the field, each 24 pixels above the last, from just above a ship at the bottom.

count: How many, as uint32.

rocks: The rocks, as list<element_type=rock>.
------------------------------------------------------------------------------------------------------------------------
function in_a_line(count) returns rocks:
    mutable out = list.new()
    mutable y = 700.0

    while more = (out.count() < count):
        out.push(resting_rock(640.0, y, rock_size.small))
        y := y - 24.0
    else done:
        pass
    return rocks = out


------------------------------------------------------------------------------------------------------------------------
A game whose ship sits at the bottom of the field, pointing up a line of small rocks.

count: How many rocks, as uint32.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function under_a_line(count) returns started:
    mutable game = in_flight()
    game.ship.at := vector(x: 640.0, y: 780.0)
    game.rocks := in_a_line(count)
    return started = game


------------------------------------------------------------------------------------------------------------------------
A frame that presses Space, frames with nothing held, and another that presses Space.

gap: How many frames with nothing held, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function firing_twice(gap) returns frames:
    mutable out = [frame(keys: [key.space])]
    out.extend(holding([], gap))
    out.push(frame(keys: [key.space]))
    out.extend(holding([], 30))
    return frames = out


------------------------------------------------------------------------------------------------------------------------
A rock that stays where it is, of crystal.

x: Where it is across, as float64.
y: Where it is down, as float64.
size: Its size, as rock_size.

made: The rock, as rock.
------------------------------------------------------------------------------------------------------------------------
function resting_crystal(x, y, size) returns made:
    mutable crystal = resting_rock(x, y, size)
    crystal.made_of := material.crystal
    return made = crystal


------------------------------------------------------------------------------------------------------------------------
A rock that stays where it is, of iron, with some of its hits left.

x: Where it is across, as float64.
y: Where it is down, as float64.
size: Its size, as rock_size.
hits: The hits it takes yet, as uint32.

made: The rock, as rock.
------------------------------------------------------------------------------------------------------------------------
function resting_iron(x, y, size, hits) returns made:
    mutable iron = resting_rock(x, y, size)
    iron.made_of := material.iron
    iron.hits_left := hits
    return made = iron


------------------------------------------------------------------------------------------------------------------------
How many of the rocks are iron.

rocks: The rocks, as list<element_type=rock>.

count: How many, as uint32.
------------------------------------------------------------------------------------------------------------------------
function iron_in(rocks) returns count:
    mutable found = 0

    for one in rocks:
        if iron = (one.made_of == material.iron):
            found := found + 1
        else not_iron:
            continue
    else no_rock:
        pass
    return count = found


------------------------------------------------------------------------------------------------------------------------
A game in flight in a wave.

wave: The wave, from 1, as uint32.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function in_wave(wave) returns started:
    mutable game = in_flight()
    game.wave := wave
    return started = game


------------------------------------------------------------------------------------------------------------------------
A game with two hundred small rocks of one material in a grid, 60 pixels apart, with a shot resting on each, and the
ship at the bottom, clear of them.

made_of: What the rocks are made of, as material.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function a_grid_shot_at(made_of) returns started:
    mutable game = in_flight()
    game.ship.at := vector(x: 640.0, y: 780.0)
    mutable rocks = list.new()
    mutable shots = list.new()
    mutable y = 100.0

    while rows = (rocks.count() < 200):
        mutable x = 40.0

        while columns = (x < field.width - 80.0):
            mutable one = resting_rock(x, y, rock_size.small)
            one.made_of := made_of
            rocks.push(one)
            shots.push(resting_shot(x, y))
            x := x + 60.0
        else row_done:
            pass
        y := y + 60.0
    else grid_done:
        pass
    game.rocks := rocks
    game.shots := shots
    return started = game


------------------------------------------------------------------------------------------------------------------------
A pod that drifts across.

x: Where it is across, as float64.
y: Where it is down, as float64.
speed_x: How fast it drifts across, in pixels a second, as float64.
holds: What it holds, as pod_kind.

made: The pod, as pod.
------------------------------------------------------------------------------------------------------------------------
function drifting_pod(x, y, speed_x, holds) returns made:
    return made = pod(at: vector(x: x, y: y), velocity: vector(x: speed_x, y: 0.0), holds: holds, steps_left: pods.lasts)


------------------------------------------------------------------------------------------------------------------------
A game whose ship sits at the centre on a pod, with one rock resting in a far corner, so that no wave comes.

holds: What the pod holds, as pod_kind.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function on_a_pod(holds) returns started:
    mutable game = in_flight()
    game.rocks := [resting_rock(1200.0, 740.0, rock_size.small)]
    game.pods := [drifting_pod(640.0, 400.0, 0.0, holds)]
    return started = game


------------------------------------------------------------------------------------------------------------------------
Frames with nothing held, then frames that hold Space.

waiting: How many frames with nothing held, as uint32.
firing: How many frames that hold Space, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function waiting_then_firing(waiting, firing) returns frames:
    mutable out = holding([], waiting)
    out.extend(holding([key.space], firing))
    return frames = out


------------------------------------------------------------------------------------------------------------------------
Frames with nothing held, then frames that press Space and let it go, one frame each, over and over.

waiting: How many frames with nothing held, as uint32.
presses: How many presses, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function waiting_then_tapping(waiting, presses) returns frames:
    mutable out = holding([], waiting)
    out.extend(tapping(presses))
    return frames = out


------------------------------------------------------------------------------------------------------------------------
How many pods hold what.

pods: The pods, as list<element_type=pod>.
holds: What they hold, as pod_kind.

count: How many, as uint32.
------------------------------------------------------------------------------------------------------------------------
function holding_pods(pods, holds) returns count:
    mutable found = 0

    for one in pods:
        if same = (one.holds == holds):
            found := found + 1
        else other:
            continue
    else no_pod:
        pass
    return count = found


------------------------------------------------------------------------------------------------------------------------
A game in wave 1 with one rock resting in a far corner, so that no wave is due, a drone due in the next step, and a
ship nothing can hurt for 100 s.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function drone_on_the_way() returns started:
    mutable game = in_flight()
    game.rocks := [resting_rock(1200.0, 740.0, rock_size.small)]
    game.drone_in := 0.01
    game.ship.guarded := 100.0
    return started = game


------------------------------------------------------------------------------------------------------------------------
A drone that stays where it is.

x: Where it is across, as float64.
y: Where it is down, as float64.
hunter: Whether it is a hunter, as boolean.
steps: How many steps until it may fire, as uint32.

made: The drone, as drone.
------------------------------------------------------------------------------------------------------------------------
function resting_drone(x, y, hunter, steps) returns made:
    return made = drone(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), hunter: hunter, fire_steps: steps)


------------------------------------------------------------------------------------------------------------------------
New drones, one after another, for the wave the game is in.

game: The game, whose dice are rolled, as game.
count: How many, as uint32.

made: The drones, as list<element_type=drone>.
------------------------------------------------------------------------------------------------------------------------
function drones_sent(mutable game, count) returns made:
    mutable out = list.new()

    while more = (out.count() < count):
        one = new_drone(mutable game)
        out.push(one)
    else done:
        pass
    return made = out


------------------------------------------------------------------------------------------------------------------------
How many of the drones are hunters.

crossing: The drones, as list<element_type=drone>.

count: How many, as uint32.
------------------------------------------------------------------------------------------------------------------------
function hunters_in(crossing) returns count:
    mutable found = 0

    for one in crossing:
        if hunting = one.hunter:
            found := found + 1
        else large:
            continue
    else no_drone:
        pass
    return count = found


------------------------------------------------------------------------------------------------------------------------
How many of the rocks are crystal.

rocks: The rocks, as list<element_type=rock>.

count: How many, as uint32.
------------------------------------------------------------------------------------------------------------------------
function crystal_in(rocks) returns count:
    mutable found = 0

    for one in rocks:
        if crystal = (one.made_of == material.crystal):
            found := found + 1
        else stone:
            continue
    else no_rock:
        pass
    return count = found


------------------------------------------------------------------------------------------------------------------------
A game that waits for a wave of fourteen large rocks, due in the next step.

wave: The wave before it, from 13, as uint32.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function waiting_for_wave(wave) returns started:
    mutable game = in_flight()
    game.wave := wave
    game.wave_due := true
    game.wave_in := 0.01
    return started = game


------------------------------------------------------------------------------------------------------------------------
A frame that presses Down, frames with nothing held, and another that presses Down.

gap: How many frames with nothing held, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function blinking_twice(gap) returns frames:
    mutable out = [frame(keys: [key.down])]
    out.extend(holding([], gap))
    out.push(frame(keys: [key.down]))
    return frames = out


------------------------------------------------------------------------------------------------------------------------
A cockpit whose window shows these frames and is then closed, and whose clock moves on one step, 1/60 s, each frame.

frames: The keys held in each frame, as list<element_type=frame>.

made: The cockpit, as cockpit.
------------------------------------------------------------------------------------------------------------------------
function step_by_step(frames) returns made:
    return made = cockpit(window: fake window(frames: frames), clock: fake clock(tick: 16667us), forever: fake forever)


------------------------------------------------------------------------------------------------------------------------
A cockpit whose window shows these frames and is then closed, and whose clock moves on a quarter of a second, 15 steps,
each frame.

frames: The keys held in each frame, as list<element_type=frame>.

made: The cockpit, as cockpit.
------------------------------------------------------------------------------------------------------------------------
function quarter_by_quarter(frames) returns made:
    return made = cockpit(window: fake window(frames: frames), clock: fake clock(tick: 250ms), forever: fake forever)


------------------------------------------------------------------------------------------------------------------------
A game from a seed, moved on a step at a time with the same keys held, without a window: the rules alone.

seed: The seed, as uint64.
keys: The keys held at every step, as list<element_type=key>.
count: The most steps, as uint32.

again: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function replayed(seed, keys, count) returns again:
    mutable game = new_game(seed)
    mutable steps = 0

    while going = ((not game.over) and (steps < count)):
        advance(mutable game, controls_from(keys))
        steps := steps + 1
    else over:
        pass
    return again = game


------------------------------------------------------------------------------------------------------------------------
Whether every rock is at an edge of the field, and at least 240 pixels from a point.

rocks: The rocks, as list<element_type=rock>.
from: The point, as vector.

clear: Whether they are, as boolean.
------------------------------------------------------------------------------------------------------------------------
function at_the_edges_clear_of(rocks, from) returns clear:
    mutable all = true

    for one in rocks:
        at_an_edge = ((one.at.x < 5.0) or (one.at.x > 1275.0) or (one.at.y < 5.0) or (one.at.y > 795.0))

        if wrong = ((not at_an_edge) or (distance(one.at, from) < 240.0)):
            all := false
        else right:
            continue
    else no_rock:
        pass
    return clear = all


-- A player who asks for a game gets one: wave 1 is 1.5 s away, with three ships and no score, and the player flies it.
test a_player_launches_a_game
        covers use case launch_a_game:
    inject:
            onlooker = acting.given(player.onlooker)
            random = fake random(seed: 7)
    when:
        started = launch()
    then:
        wave_one_coming = (started.game.wave_due and (started.game.wave == 0) and (started.game.wave_in == 1.5))
        three_ships = (started.game.flying and (started.game.spare == 2))
        no_score = (started.game.score == 0)
        piloted = (started.pilot.role() == "player.pilot")


-- A pilot flies a game, thrusting and firing, until the last ship is lost; it ends with its score and wave.
test a_pilot_flies_a_game_to_its_end
        covers use case fly_a_game:
    given:
        mutable game = new_game(7)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = quarter_by_quarter(holding([key.up, key.space], 400))
    when:
        ended = fly(mutable game) or fail
    then:
        over = game.over
        scored = (ended == summary(score: game.score, wave: game.wave))
        something_scored = (ended.score > 0)
        drawn_before_the_window_closed = (cockpit.window.frames_shown() < 400)


-- A window closed during a game ends it there, with no score.
test a_window_closed_ends_a_game
        covers use case fly_a_game > play.closed:
    given:
        mutable game = new_game(7)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.up, key.space], 30))
    when:
        ended = fly(mutable game)
    then:
        closed = (ended == result.err(flight_end.window_closed))
        not_over = (not game.over)
        every_frame_drawn = (cockpit.window.frames_shown() == 30)


-- A player launches a game and flies it until the last ship is lost; then they are shown their score.
test a_player_flies_alone
        covers journey fly_alone:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = quarter_by_quarter(flown_then_going_on(244))
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        open = one_game()
    then:
        still_open = open
        ended_with_a_score = cockpit.window.written().contains("Score 1780   Wave 1   Ships 0")


-- Left turns the ship left, a step's turn at a time.
test left_turns_the_ship
        covers requirement ship_handling > turns:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.left], 1))
    when:
        ended = fly(mutable game)
    then:
        one_step_left = ((game.ship.heading.x > -0.0733) and (game.ship.heading.x < -0.0732))
        still_up = (game.ship.heading.y < -0.997)


-- D turns the ship right: a quarter of a second turns it 1.1 radians, at 4.4 radians a second.
test d_turns_the_ship_at_its_rate
        covers requirement ship_handling > turns:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.d], 15))
    when:
        ended = fly(mutable game)
    then:
        across = ((game.ship.heading.x > 0.890) and (game.ship.heading.x < 0.892))
        up = ((game.ship.heading.y > -0.455) and (game.ship.heading.y < -0.452))


-- Up held for a second takes a still ship to 340 pixels a second.
test up_thrusts_the_ship
        covers requirement ship_handling > thrusts:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.up], 60))
    when:
        ended = fly(mutable game)
    then:
        speed = ((game.ship.velocity.y > -340.01) and (game.ship.velocity.y < -339.99))


-- W held for two seconds takes the ship no faster than 430 pixels a second.
test w_thrusts_to_the_top_speed
        covers requirement ship_handling > thrusts:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.w], 120))
    when:
        ended = fly(mutable game)
    then:
        top_speed = ((game.ship.velocity.y > -430.01) and (game.ship.velocity.y < -429.99))


-- Without thrust a ship slows: in a second, to e^(-0.6) of its speed.
test a_ship_slows_without_thrust
        covers requirement ship_handling > thrusts:
    given:
        mutable game = in_flight()
        game.ship.velocity := vector(x: 100.0, y: 0.0)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 60))
    when:
        ended = fly(mutable game)
    then:
        slowed = ((game.ship.velocity.x > 54.87) and (game.ship.velocity.x < 54.89))


-- Space fires a shot forward at 640 pixels a second, with 0.95 s to fly.
test space_fires_a_shot
        covers requirement ship_handling > fires:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.space], 1))
    when:
        ended = fly(mutable game)
    then:
        one_shot = (game.shots.count() == 1)
        forward = (game.shots.at_number(1).velocity == vector(x: 0.0, y: -640.0))
        lasting = (game.shots.at_number(1).left < 0.95)


-- Space held fires every 0.24 s: in half a second, twice.
test space_held_fires_every_quarter_second
        covers requirement ship_handling > fires:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.space], 30))
    when:
        ended = fly(mutable game)
    then:
        twice = (game.shots.count() == 2)


-- Space pressed afresh fires sooner than held, and a ship has at most five shots in flight.
test fresh_presses_fire_sooner_up_to_five
        covers requirement ship_handling > fires:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(tapping(12))
    when:
        ended = fly(mutable game)
    then:
        three_in_under_half_a_second = (game.shots.count() >= 3)


-- Pressed afresh for most of a second, no more than five shots fly at once.
test at_most_five_shots_fly
        covers requirement ship_handling > fires:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(tapping(25))
    when:
        ended = fly(mutable game)
    then:
        five = (game.shots.count() == 5)


-- A ship that leaves on the right comes back on the left, a rock that leaves on the left comes back on the right, a
-- shot that leaves at the top comes back at the bottom, and a rock that leaves at the bottom comes back at the top.
test everything_wraps_at_every_edge
        covers requirement ship_handling > wraps_at_every_edge:
    given:
        mutable game = in_flight()
        game.ship.at := vector(x: 1279.0, y: 400.0)
        game.ship.velocity := vector(x: 120.0, y: 0.0)
        game.rocks := [drifting_rock(2.0, 100.0, -240.0, 0.0, rock_size.small), drifting_rock(100.0, 798.0, 0.0, 240.0, rock_size.small)]
        game.shots := [shot(at: vector(x: 900.0, y: 3.0), velocity: vector(x: 0.0, y: -640.0), left: 0.5)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        ship_on_the_left = (game.ship.at.x < 2.0)
        rock_on_the_right = (game.rocks.at_number(1).at.x > 1277.0)
        rock_at_the_top = (game.rocks.at_number(2).at.y < 3.0)
        shot_at_the_bottom = (game.shots.at_number(1).at.y > 792.0)


-- Down jumps the ship 230 pixels ahead.
test down_jumps_the_ship_ahead
        covers requirement blink > jumps_ahead:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.down], 1))
    when:
        ended = fly(mutable game)
    then:
        ahead = (game.ship.at == vector(x: 640.0, y: 170.0))


-- S jumps the ship too, the way it points.
test s_jumps_the_ship_the_way_it_points
        covers requirement blink > jumps_ahead:
    given:
        mutable game = in_flight()
        game.ship.heading := vector(x: 1.0, y: 0.0)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.s], 1))
    when:
        ended = fly(mutable game)
    then:
        ahead = (game.ship.at == vector(x: 870.0, y: 400.0))


-- A ship that blinks onto a rock is not hurt for the first third of a second.
test nothing_hurts_a_ship_just_blinked
        covers requirement blink > guarded:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 170.0, rock_size.large)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.down], 20))
    when:
        ended = fly(mutable game)
    then:
        unhurt = game.flying


-- Two thirds of a second after a blink, the guard is gone, and the rock destroys the ship.
test the_blinks_guard_runs_out
        covers requirement blink > guarded:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 170.0, rock_size.large)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.down], 40))
    when:
        ended = fly(mutable game)
    then:
        lost = (not game.flying)


-- A second blink before 3 s does nothing, and no bar shows while the blink recharges.
test a_blink_does_not_recharge_early
        covers requirement blink > recharges:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(blinking_twice(100))
    when:
        ended = fly(mutable game)
    then:
        once = (game.ship.at == vector(x: 640.0, y: 170.0))
        no_bar = (cockpit.window.fills() == 0)


-- After 3 s a blink is ready again: the bar shows, and the ship blinks a second time.
test a_blink_recharges_in_three_seconds
        covers requirement blink > recharges:
    given:
        mutable game = in_flight()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(blinking_twice(185))
    when:
        ended = fly(mutable game)
    then:
        twice = (game.ship.at == vector(x: 640.0, y: 740.0))
        bar_once_ready = ((cockpit.window.fills() > 0) and (cockpit.window.fills() < 10))


-- Hits a quarter of a second apart keep a streak going: six small rocks shot one after another are six hits in one
-- streak, and the sixth is worth double.
test quick_hits_keep_a_streak_going
        covers requirement streaks > keeps_going:
    given:
        mutable game = under_a_line(6)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.space], 100))
    when:
        ended = fly(mutable game)
    then:
        all_hit = game.rocks.is_empty()
        one_streak = (game.streak == 6)
        sixth_doubled = (game.score == 840)


-- A hit more than 1.6 s after the last starts a new streak.
test a_long_gap_ends_a_streak
        covers requirement streaks > keeps_going:
    given:
        mutable game = under_a_line(2)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(firing_twice(120))
    when:
        ended = fly(mutable game)
    then:
        both_hit = game.rocks.is_empty()
        a_new_streak = (game.streak == 1)


-- Every five hits in a streak raise the multiplier by one, up to four: twenty-one small rocks in a streak are worth
-- 120 five times, 240 five times, 360 five times, then 480 six times.
test the_multiplier_rises_to_four
        covers requirement streaks > multiplier:
    given:
        mutable game = under_a_line(21)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.space], 380))
    when:
        ended = fly(mutable game)
    then:
        all_hit = game.rocks.is_empty()
        one_streak = (game.streak == 21)
        multiplied = (game.score == 6480)


-- About one wave rock in six is crystal: of 1,400 large rocks, a hundred waves of fourteen, between 210 and 322 (15%
-- to 23%).
test about_one_rock_in_six_is_crystal
        covers requirement crystal_rocks > how_often:
    given:
        mutable game = waiting_for_wave(13)
    when:
        made = new_rocks(mutable game, 1400)
    then:
        about_a_sixth = ((crystal_in(made) >= 210) and (crystal_in(made) <= 322))


-- A crystal rock in the field is drawn blue.
test crystal_is_drawn_blue
        covers requirement crystal_rocks > how_often:
    given:
        mutable game = in_flight()
        game.rocks := [resting_crystal(200.0, 150.0, rock_size.large)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        blue = (cockpit.window.drawn_in(palette.crystal) == 1)


-- A shot that hits a large crystal rock breaks it into three medium ones, of crystal.
test a_crystal_rock_breaks_in_three
        covers requirement crystal_rocks > splits_in_three:
    given:
        mutable game = in_flight()
        game.rocks := [resting_crystal(640.0, 150.0, rock_size.large)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        three = (game.rocks.count() == 3)
        crystal = (crystal_in(game.rocks) == 3)


-- Crystal is worth double: large 50, medium 120 and small 240.
test crystal_is_worth_double
        covers requirement crystal_rocks > worth_double:
    given:
        mutable game = in_flight()
        game.rocks := [resting_crystal(200.0, 150.0, rock_size.large), resting_crystal(640.0, 150.0, rock_size.medium), resting_crystal(1080.0, 150.0, rock_size.small)]
        game.shots := [resting_shot(200.0, 150.0), resting_shot(640.0, 150.0), resting_shot(1080.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        worth = (game.score == 410)


-- Waves 1 and 2 have no iron: of 1,400 rocks made for wave 2, none.
test no_iron_before_wave_three
        covers requirement iron_rocks > from_wave_three:
    given:
        mutable game = in_wave(2)
    when:
        made = new_rocks(mutable game, 1400)
    then:
        none = (iron_in(made) == 0)


-- Wave 3 is about a tenth iron: of 1,400 rocks, between 98 and 182 (7% to 13%).
test wave_three_is_about_a_tenth_iron
        covers requirement iron_rocks > from_wave_three:
    given:
        mutable game = in_wave(3)
    when:
        made = new_rocks(mutable game, 1400)
    then:
        about_a_tenth = ((iron_in(made) >= 98) and (iron_in(made) <= 182))


-- From wave 8 on, about three tenths are iron: of 1,400 rocks in wave 12, between 350 and 490 (25% to 35%).
test later_waves_are_about_three_tenths_iron
        covers requirement iron_rocks > from_wave_three:
    given:
        mutable game = in_wave(12)
    when:
        made = new_rocks(mutable game, 1400)
    then:
        about_three_tenths = ((iron_in(made) >= 350) and (iron_in(made) <= 490))


-- A first shot that hits a large iron rock leaves it whole, scores nothing, and is used up.
test a_first_hit_leaves_iron_whole
        covers requirement iron_rocks > two_hits:
    given:
        mutable game = in_flight()
        game.rocks := [resting_iron(640.0, 150.0, rock_size.large, 2)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        whole = ((game.rocks.count() == 1) and (game.rocks.at_number(1).size == rock_size.large))
        nothing_scored = (game.score == 0)
        spent = game.shots.is_empty()


-- A second shot breaks the large iron rock into two medium ones, of iron, which take two hits each.
test a_second_hit_breaks_iron
        covers requirement iron_rocks > two_hits:
    given:
        mutable game = in_flight()
        game.rocks := [resting_iron(640.0, 150.0, rock_size.large, 1)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        two = (game.rocks.count() == 2)
        iron = (iron_in(game.rocks) == 2)
        two_hits_each = ((game.rocks.at_number(1).hits_left == 2) and (game.rocks.at_number(2).hits_left == 2))


-- A hit iron rock is drawn cracked: its rust disc and a rust line across it.
test a_hit_iron_rock_is_drawn_cracked
        covers requirement iron_rocks > two_hits:
    given:
        mutable game = in_flight()
        game.rocks := [resting_iron(640.0, 150.0, rock_size.large, 2)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        rust = (cockpit.window.drawn_in(palette.iron) == 2)


-- Iron is worth triple: large 75, medium 180 and small 360.
test iron_is_worth_triple
        covers requirement iron_rocks > worth_triple:
    given:
        mutable game = in_flight()
        game.rocks := [resting_iron(200.0, 150.0, rock_size.large, 1), resting_iron(640.0, 150.0, rock_size.medium, 1), resting_iron(1080.0, 150.0, rock_size.small, 1)]
        game.shots := [resting_shot(200.0, 150.0), resting_shot(640.0, 150.0), resting_shot(1080.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        worth = (game.score == 615)


-- About one broken crystal rock in four or five leaves a pod: of two hundred small crystal rocks shot at once, between
-- 26 and 62 (13% to 31%), of every kind.
test broken_crystal_leaves_pods
        covers requirement pods > dropped_by_crystal:
    given:
        mutable game = a_grid_shot_at(material.crystal)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        all_broken = game.rocks.is_empty()
        about_a_fifth = ((game.pods.count() >= 26) and (game.pods.count() <= 62))
        every_kind = ((holding_pods(game.pods, pod_kind.rapid) > 0) and (holding_pods(game.pods, pod_kind.spread) > 0) and (holding_pods(game.pods, pod_kind.shield) > 0))


-- Broken stone leaves no pod: of two hundred small stone rocks shot at once, none.
test broken_stone_leaves_no_pod
        covers requirement pods > dropped_by_crystal:
    given:
        mutable game = a_grid_shot_at(material.stone)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        all_broken = game.rocks.is_empty()
        none = game.pods.is_empty()


-- A pod drifts, and is still there a step short of 9 s: at 25 pixels a second, 539 steps take it 224.6 pixels.
test a_pod_drifts_for_nine_seconds
        covers requirement pods > dropped_by_crystal:
    given:
        mutable game = on_a_pod(pod_kind.shield)
        game.pods := [drifting_pod(200.0, 200.0, 25.0, pod_kind.shield)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 539))
    when:
        ended = fly(mutable game)
    then:
        there = (game.pods.count() == 1)
        drifted = ((game.pods.at_number(1).at.x > 424.5) and (game.pods.at_number(1).at.x < 424.7))


-- After 9 s a pod is gone.
test a_pod_is_gone_after_nine_seconds
        covers requirement pods > dropped_by_crystal:
    given:
        mutable game = on_a_pod(pod_kind.shield)
        game.pods := [drifting_pod(200.0, 200.0, 25.0, pod_kind.shield)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 540))
    when:
        ended = fly(mutable game)
    then:
        gone = game.pods.is_empty()


-- Flying into a pod collects it: the pod is gone and the ship has what it held.
test flying_into_a_pod_collects_it
        covers requirement pods > collected_by_touch:
    given:
        mutable game = on_a_pod(pod_kind.shield)
        game.pods := [drifting_pod(640.0, 330.0, 0.0, pod_kind.shield)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.up], 30))
    when:
        ended = fly(mutable game)
    then:
        collected = game.pods.is_empty()
        shield = game.shielded


-- A pod the ship does not touch stays where it is.
test a_pod_not_touched_stays
        covers requirement pods > collected_by_touch:
    given:
        mutable game = on_a_pod(pod_kind.shield)
        game.pods := [drifting_pod(640.0, 330.0, 0.0, pod_kind.shield)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 30))
    when:
        ended = fly(mutable game)
    then:
        there = (game.pods.count() == 1)
        no_shield = (not game.shielded)


-- With rapid fire, Space held fires every 0.075 s: in half a second, six times, where a plain gun fires twice.
test rapid_fire_fires_every_seventy_five_thousandths
        covers requirement pods > rapid_fire:
    given:
        mutable game = on_a_pod(pod_kind.rapid)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.space], 30))
    when:
        ended = fly(mutable game)
    then:
        six = (game.shots.count() == 6)


-- With rapid fire, no more than eight shots fly at once.
test rapid_fire_has_at_most_eight_in_flight
        covers requirement pods > rapid_fire:
    given:
        mutable game = on_a_pod(pod_kind.rapid)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.space], 120))
    when:
        ended = fly(mutable game)
    then:
        eight = (game.shots.count() == 8)


-- Rapid fire lasts 10 s: half a second before its end, Space held still fires six times in half a second.
test rapid_fire_lasts_ten_seconds
        covers requirement pods > rapid_fire:
    given:
        mutable game = on_a_pod(pod_kind.rapid)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(waiting_then_firing(570, 30))
    when:
        ended = fly(mutable game)
    then:
        six = (game.shots.count() == 6)


-- After 10 s rapid fire is gone: Space held fires twice in half a second, as a plain gun does.
test rapid_fire_runs_out
        covers requirement pods > rapid_fire:
    given:
        mutable game = on_a_pod(pod_kind.rapid)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(waiting_then_firing(600, 30))
    when:
        ended = fly(mutable game)
    then:
        twice = (game.shots.count() == 2)
        plain = (game.gun == gun.plain)


-- With spread shot, Space fires three shots at once: one straight ahead, and one 0.2 radians to each side.
test spread_shot_fires_three_at_once
        covers requirement pods > spread_shot:
    given:
        mutable game = on_a_pod(pod_kind.spread)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(waiting_then_firing(1, 1))
    when:
        ended = fly(mutable game)
    then:
        three = (game.shots.count() == 3)
        straight = (game.shots.at_number(2).velocity == vector(x: 0.0, y: -640.0))
        left = ((game.shots.at_number(1).velocity.x > -127.2) and (game.shots.at_number(1).velocity.x < -127.1))
        right = ((game.shots.at_number(3).velocity.x > 127.1) and (game.shots.at_number(3).velocity.x < 127.2))
        tilted = ((game.shots.at_number(1).velocity.y > -627.3) and (game.shots.at_number(1).velocity.y < -627.2))


-- With spread shot, no more than nine shots fly at once: three volleys, and no fourth.
test spread_shot_has_at_most_nine_in_flight
        covers requirement pods > spread_shot:
    given:
        mutable game = on_a_pod(pod_kind.spread)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(waiting_then_tapping(1, 12))
    when:
        ended = fly(mutable game)
    then:
        nine = (game.shots.count() == 9)


-- After 10 s spread shot is gone: Space fires one shot.
test spread_shot_runs_out
        covers requirement pods > spread_shot:
    given:
        mutable game = on_a_pod(pod_kind.spread)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(waiting_then_firing(600, 1))
    when:
        ended = fly(mutable game)
    then:
        one = (game.shots.count() == 1)


-- A shield takes a rock's hit in place of the ship: the ship flies on with every ship it had, the shield is gone, and
-- the rock breaks.
test a_shield_takes_a_rocks_hit
        covers requirement pods > shield:
    given:
        mutable game = on_a_pod(pod_kind.shield)
        game.rocks.push(drifting_rock(640.0, 330.0, 0.0, 300.0, rock_size.small))
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 30))
    when:
        ended = fly(mutable game)
    then:
        flying = game.flying
        every_ship = (game.spare == 2)
        spent = (not game.shielded)
        broken = (game.score == 120)


-- A shield takes one hit only: a second rock, after the shield's 1 s guard, destroys the ship.
test a_shield_takes_one_hit
        covers requirement pods > shield:
    given:
        mutable game = on_a_pod(pod_kind.shield)
        game.rocks.push(drifting_rock(640.0, 330.0, 0.0, 300.0, rock_size.small))
        game.rocks.push(drifting_rock(640.0, 30.0, 0.0, 300.0, rock_size.small))
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 120))
    when:
        ended = fly(mutable game)
    then:
        lost = (game.spare == 1)


-- During a wave a large drone comes in from one side of the field, and crosses it.
test a_drone_comes_during_a_wave
        covers requirement drones > large_drone:
    given:
        mutable game = drone_on_the_way()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 2))
    when:
        ended = fly(mutable game)
    then:
        one = (game.drones.count() == 1)
        large = (not game.drones.at_number(1).hunter)
        coming_in = ((game.drones.at_number(1).at.x > -30.0) and (game.drones.at_number(1).at.x < -26.0))


-- A large drone over the field fires in any direction: five seconds in, the two shots still flying fly at 330 pixels a
-- second, different ways.
test a_large_drone_fires_anywhere
        covers requirement drones > large_drone:
    given:
        mutable game = drone_on_the_way()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 300))
    when:
        ended = fly(mutable game)
    then:
        crossing = ((game.drones.at_number(1).at.x > 510.0) and (game.drones.at_number(1).at.x < 530.0))
        two = (game.zaps.count() == 2)
        shot_speed = ((length(game.zaps.at_number(1).velocity) > 329.99) and (length(game.zaps.at_number(1).velocity) < 330.01))
        different_ways = (game.zaps.at_number(1).velocity != game.zaps.at_number(2).velocity)


-- A large drone that has crossed the field is gone.
test a_large_drone_crosses_and_is_gone
        covers requirement drones > large_drone:
    given:
        mutable game = drone_on_the_way()
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 750))
    when:
        ended = fly(mutable game)
    then:
        gone = game.drones.is_empty()


-- A drone's shot destroys an unguarded ship.
test a_drones_shot_destroys_the_ship
        covers requirement drones > large_drone:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(1200.0, 740.0, rock_size.small)]
        game.zaps := [shot(at: vector(x: 540.0, y: 400.0), velocity: vector(x: 330.0, y: 0.0), left: 1.8)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 30))
    when:
        ended = fly(mutable game)
    then:
        lost = (game.spare == 1)


-- Shooting down a large drone is worth 250.
test a_large_drone_is_worth_250
        covers requirement drones > large_drone:
    given:
        mutable game = in_flight()
        game.drones := [resting_drone(640.0, 150.0, false, 30)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        downed = game.drones.is_empty()
        worth = (game.score == 250)


-- No hunter comes before wave 3: of 1,400 drones sent in wave 2, none.
test no_hunter_before_wave_three
        covers requirement drones > hunter:
    given:
        mutable game = in_wave(2)
    when:
        sent = drones_sent(mutable game, 1400)
    then:
        none = (hunters_in(sent) == 0)


-- From wave 3 hunters come: of 1,400 drones sent in wave 3, between 196 and 364 (14% to 26%).
test hunters_come_from_wave_three
        covers requirement drones > hunter:
    given:
        mutable game = in_wave(3)
    when:
        sent = drones_sent(mutable game, 1400)
    then:
        about_a_fifth = ((hunters_in(sent) >= 196) and (hunters_in(sent) <= 364))


-- A hunter aims at the ship: in wave 3, its shot flies at the ship, off by no more than a third of the way across.
test a_hunter_aims_at_the_ship
        covers requirement drones > hunter:
    given:
        mutable game = in_wave(3)
        game.rocks := [resting_rock(1200.0, 740.0, rock_size.small)]
        game.drones := [resting_drone(200.0, 400.0, true, 1)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        one = (game.zaps.count() == 1)
        at_the_ship = (game.zaps.at_number(1).velocity.x > 300.0)
        within_the_miss = ((game.zaps.at_number(1).velocity.y > -110.0) and (game.zaps.at_number(1).velocity.y < 110.0))


-- Shooting down a hunter is worth 700.
test a_hunter_is_worth_700
        covers requirement drones > hunter:
    given:
        mutable game = in_wave(3)
        game.drones := [resting_drone(640.0, 150.0, true, 30)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        downed = game.drones.is_empty()
        worth = (game.score == 700)


-- A shot that hits a large rock breaks it into two medium ones, and is used up.
test a_shot_breaks_a_large_rock_in_two
        covers requirement breaking_rock > large_into_two_medium:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 150.0, rock_size.large)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        two = (game.rocks.count() == 2)
        medium = ((game.rocks.at_number(1).size == rock_size.medium) and (game.rocks.at_number(2).size == rock_size.medium))
        spent = game.shots.is_empty()


-- A shot that hits a medium rock breaks it into two small ones.
test a_shot_breaks_a_medium_rock_in_two
        covers requirement breaking_rock > medium_into_two_small:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 150.0, rock_size.medium)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        two = (game.rocks.count() == 2)
        small = ((game.rocks.at_number(1).size == rock_size.small) and (game.rocks.at_number(2).size == rock_size.small))


-- A shot that hits a small rock destroys it.
test a_shot_destroys_a_small_rock
        covers requirement breaking_rock > small_is_destroyed:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 150.0, rock_size.small)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        none_left = game.rocks.is_empty()


-- Of two shots, the one that hits a rock is used up, and the other flies on.
test a_shot_that_hits_is_spent
        covers requirement breaking_rock > shot_is_spent:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 150.0, rock_size.large)]
        game.shots := [resting_shot(640.0, 150.0), resting_shot(200.0, 600.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        one_left = (game.shots.count() == 1)
        the_miss = (game.shots.at_number(1).at == vector(x: 200.0, y: 600.0))


-- Wave 1 comes 1.5 s after launch, with four large rocks.
test wave_one_comes_after_a_second_and_a_half
        covers requirement waves > first_wave:
    given:
        mutable game = new_game(7)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 91))
    when:
        ended = fly(mutable game)
    then:
        wave_one = (game.wave == 1)
        four = (game.rocks.count() == 4)
        large = ((game.rocks.at_number(1).size == rock_size.large) and (game.rocks.at_number(4).size == rock_size.large))


-- Wave 1 does not come before 1.5 s.
test wave_one_does_not_come_early
        covers requirement waves > first_wave:
    given:
        mutable game = new_game(7)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 85))
    when:
        ended = fly(mutable game)
    then:
        no_wave = (game.wave == 0)
        no_rock = game.rocks.is_empty()


-- Wave 4 has seven large rocks: one more than wave 3.
test wave_four_has_seven_rocks
        covers requirement waves > one_more_each_wave:
    given:
        mutable game = in_flight()
        game.wave := 3
        game.wave_due := true
        game.wave_in := 0.01
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        wave_four = (game.wave == 4)
        seven = (game.rocks.count() == 7)


-- No wave has more than fourteen large rocks.
test wave_twenty_has_fourteen_rocks
        covers requirement waves > one_more_each_wave:
    given:
        mutable game = in_flight()
        game.wave := 19
        game.wave_due := true
        game.wave_in := 0.01
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        fourteen = (game.rocks.count() == 14)


-- A wave's rocks appear at the edges, none within 240 pixels of the ship, even a ship near a corner.
test rocks_appear_clear_of_the_ship
        covers requirement waves > clear_of_the_ship:
    given:
        mutable game = in_flight()
        game.ship.at := vector(x: 60.0, y: 60.0)
        game.wave := 13
        game.wave_due := true
        game.wave_in := 0.01
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        fourteen = (game.rocks.count() == 14)
        clear = at_the_edges_clear_of(game.rocks, game.ship.at)


-- When the last rock is destroyed, the next wave comes 2.5 s later, with one more rock.
test a_cleared_wave_brings_the_next
        covers requirement waves > cleared_wave_brings_the_next:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 150.0, rock_size.small)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 152))
    when:
        ended = fly(mutable game)
    then:
        wave_two = (game.wave == 2)
        five = (game.rocks.count() == 5)


-- The next wave does not come before 2.5 s.
test the_next_wave_does_not_come_early
        covers requirement waves > cleared_wave_brings_the_next:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 150.0, rock_size.small)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 145))
    when:
        ended = fly(mutable game)
    then:
        still_wave_one = (game.wave == 1)
        coming = game.wave_due


-- A game starts with three ships: one in the field, two waiting.
test a_game_starts_with_three_ships
        covers requirement ships_and_lives > three_ships:
    inject:
            onlooker = acting.given(player.onlooker)
            random = fake random(seed: 11)
    when:
        started = launch()
    then:
        one_flying = started.game.flying
        two_waiting = (started.game.spare == 2)


-- A rock that touches an unguarded ship destroys it, and breaks as if shot.
test a_rock_destroys_the_ship
        covers requirement ships_and_lives > rock_destroys_the_ship:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 400.0, rock_size.large)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        lost = (not game.flying)
        one_less = (game.spare == 1)
        broken = (game.rocks.count() == 2)
        scored = (game.score == 25)


-- A lost ship comes back 2 s later, at the centre, still.
test a_lost_ship_comes_back_at_the_centre
        covers requirement ships_and_lives > comes_back:
    given:
        mutable game = in_flight()
        game.ship.at := vector(x: 300.0, y: 300.0)
        game.rocks := [resting_rock(300.0, 300.0, rock_size.small)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 122))
    when:
        ended = fly(mutable game)
    then:
        back = game.flying
        at_the_centre = (game.ship.at == vector(x: 640.0, y: 400.0))
        one_waiting = (game.spare == 1)


-- A lost ship does not come back before 2 s.
test a_lost_ship_does_not_come_back_early
        covers requirement ships_and_lives > comes_back:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(640.0, 400.0, rock_size.small)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 115))
    when:
        ended = fly(mutable game)
    then:
        not_yet = (not game.flying)


-- A new ship sitting on a rock is not hurt for nearly 3 s.
test a_new_ship_is_guarded
        covers requirement ships_and_lives > new_ship_is_guarded:
    given:
        mutable game = new_game(7)
        game.wave_due := false
        game.rocks := [resting_rock(640.0, 400.0, rock_size.large)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 175))
    when:
        ended = fly(mutable game)
    then:
        unhurt = (game.flying and (game.spare == 2))


-- A new ship's guard runs out after 3 s, and then a rock destroys it.
test a_new_ships_guard_runs_out
        covers requirement ships_and_lives > new_ship_is_guarded:
    given:
        mutable game = new_game(7)
        game.wave_due := false
        game.rocks := [resting_rock(640.0, 400.0, rock_size.large)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 185))
    when:
        ended = fly(mutable game)
    then:
        lost = (not game.flying)


-- A new ship blinks: in its first second it is drawn in only some frames, and an unguarded ship in every one.
test a_new_ship_blinks
        covers requirement ships_and_lives > new_ship_is_guarded:
    given:
        mutable game = new_game(7)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 60))
    when:
        ended = fly(mutable game)
    then:
        sometimes = ((cockpit.window.lines() > 30) and (cockpit.window.lines() < 150))


-- Reaching 10,000 points earns another ship.
test ten_thousand_points_earn_a_ship
        covers requirement ships_and_lives > another_ship_every_ten_thousand:
    given:
        mutable game = in_flight()
        game.score := 9990
        game.rocks := [resting_rock(640.0, 150.0, rock_size.small)]
        game.shots := [resting_shot(640.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        three_waiting = (game.spare == 3)
        next_at_twenty_thousand = (game.next_extra == 20000)


-- The game is over when the last ship is lost: flying it ends there, with its score.
test losing_the_last_ship_ends_the_game
        covers requirement ships_and_lives > over_when_out_of_ships:
    given:
        mutable game = in_flight()
        game.spare := 0
        game.rocks := [resting_rock(640.0, 400.0, rock_size.small)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 10))
    when:
        ended = fly(mutable game)
    then:
        over = (ended == result.ok(summary(score: 120, wave: 1)))
        at_once = (cockpit.window.frames_shown() == 1)


-- A large stone rock is worth 25 points, a medium one 60 and a small one 120.
test stone_is_worth_25_60_and_120
        covers requirement points > stone:
    given:
        mutable game = in_flight()
        game.rocks := [resting_rock(200.0, 150.0, rock_size.large), resting_rock(640.0, 150.0, rock_size.medium), resting_rock(1080.0, 150.0, rock_size.small)]
        game.shots := [resting_shot(200.0, 150.0), resting_shot(640.0, 150.0), resting_shot(1080.0, 150.0)]
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([], 1))
    when:
        ended = fly(mutable game)
    then:
        worth = (game.score == 205)


-- A game flown through the window is the game its seed and keys give, step by step, with no window at all.
test the_same_seed_and_keys_give_the_same_game
        covers requirement replayable > same_seed_same_game:
    given:
        mutable game = new_game(41)
    inject:
            pilot = acting.given(player.pilot)
            cockpit = step_by_step(holding([key.up, key.left, key.space], 600))
    when:
        ended = fly(mutable game)
    then:
        the_same = (game == replayed(41, [key.up, key.left, key.space], 600))
        not_the_same_as_another_seed = (game != replayed(42, [key.up, key.left, key.space], 600))


-- The game's own generator gives the numbers Park and Miller's minimal standard gives (its multiplier of 48,271), from
-- the seed alone.
test the_dice_are_the_minimal_standard
        covers requirement replayable > portable_arithmetic:
    given:
        mutable game = new_game(1)
    when:
        first = rolled(mutable game)
    then:
        state = (game.dice.state == 48271)
        value = ((first > 0.0000224) and (first < 0.0000225))
