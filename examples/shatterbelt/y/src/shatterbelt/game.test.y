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
A shot that does not move.

x: Where it is across, as float64.
y: Where it is down, as float64.
left: How long it has left, in seconds, as float64.

made: The shot, as shot.
------------------------------------------------------------------------------------------------------------------------
function still_shot(x, y, left) returns made:
    return made = shot(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), left: left)


------------------------------------------------------------------------------------------------------------------------
Nothing held down.

held: The controls, as controls.
------------------------------------------------------------------------------------------------------------------------
function nothing_held() returns held:
    return held = controls(left: false, right: false, thrust: false, fire: false, blink: false)


------------------------------------------------------------------------------------------------------------------------
Space held down, and nothing else.

held: The controls, as controls.
------------------------------------------------------------------------------------------------------------------------
function firing() returns held:
    return held = controls(left: false, right: false, thrust: false, fire: true, blink: false)


------------------------------------------------------------------------------------------------------------------------
Down held down, and nothing else.

held: The controls, as controls.
------------------------------------------------------------------------------------------------------------------------
function blinking() returns held:
    return held = controls(left: false, right: false, thrust: false, fire: false, blink: true)


------------------------------------------------------------------------------------------------------------------------
A kept score from wave 1.

place: Its place, as uint32.
score: The score, as uint32.

made: The kept score, as kept_score.
------------------------------------------------------------------------------------------------------------------------
function kept(place, score) returns made:
    return made = kept_score(place: place, score: score, wave: 1)


------------------------------------------------------------------------------------------------------------------------
The best ten, full: 1,000 points in first place, down to 100 in tenth.

best: The scores, as list<element_type=kept_score>.
------------------------------------------------------------------------------------------------------------------------
function full_ten() returns best:
    return best = [kept(1, 1000), kept(2, 900), kept(3, 800), kept(4, 700), kept(5, 600), kept(6, 500), kept(7, 400), kept(8, 300), kept(9, 200), kept(10, 100)]


-- A new game waits for wave 1 with no score, its ship at the centre and two more waiting.
test a_new_game_waits_for_wave_one
        covers new_game:
    when:
        started = new_game(7)
    then:
        no_wave_yet = (started.wave == 0)
        wave_one_due = (started.wave_due and (started.wave_in == 1.5))
        two_waiting = (started.spare == 2)
        no_score = (started.score == 0)
        flying = started.flying


-- A new ship is at the centre of the field, still, pointing up, and guarded for 3 s.
test a_new_ship_is_guarded_at_the_centre
        covers new_ship:
    when:
        made = new_ship()
    then:
        at_the_centre = (made.at == vector(x: 640.0, y: 400.0))
        still = (made.velocity == vector(x: 0.0, y: 0.0))
        pointing_up = (made.heading == vector(x: 0.0, y: -1.0))
        guarded = (made.guarded == 3.0)


-- A turns left, W thrusts and Space fires.
test the_letters_and_space_are_controls
        covers controls_from:
    when:
        read = controls_from([key.a, key.w, key.space])
    then:
        left = read.left
        not_right = (not read.right)
        thrust = read.thrust
        fire = read.fire
        no_blink = (not read.blink)


-- Either of two keys held counts.
test either_key_counts
        covers either:
    when:
        down = either([key.d], key.right, key.d)
    then:
        held = down


-- A step moves the game on: here the ship moves nothing, and wave 1 comes a step nearer.
test a_step_moves_the_game_on
        covers advance:
    given:
        mutable game = new_game(7)
    when:
        advance(mutable game, nothing_held())
    then:
        nearer = (game.wave_in < 1.5)
        still_flying = game.flying


-- A ship in the field is handled.
test a_ship_in_the_field_turns
        covers steer > aboard:
    given:
        mutable game = flying()
    when:
        steer(mutable game, controls(left: true, right: false, thrust: false, fire: false, blink: false))
    then:
        turned = (game.ship.heading.x < 0.0)


-- A ship coming back is not handled.
test a_ship_coming_back_does_not_turn
        covers steer > waiting:
    given:
        mutable game = flying()
        game.flying := false
    when:
        steer(mutable game, controls(left: true, right: false, thrust: false, fire: false, blink: false))
    then:
        not_turned = (game.ship.heading == vector(x: 0.0, y: -1.0))


-- A ship with thrust gains speed and moves along its heading, and its guard runs down.
test a_handled_ship_moves_and_its_guard_runs_down
        covers handled:
    when:
        moved = handled(new_ship(), controls(left: false, right: false, thrust: true, fire: false, blink: false))
    then:
        faster = (moved.velocity.y < 0.0)
        moved_up = (moved.at.y < 400.0)
        less_guarded = (moved.guarded < 3.0)


-- Turning left turns the heading anticlockwise, by 4.4 radians a second.
test left_turns_anticlockwise
        covers turned_left > left:
    when:
        now = turned_left(vector(x: 0.0, y: -1.0), true)
    then:
        to_the_left = (now.x < 0.0)
        by_a_step = ((now.x > -0.074) and (now.x < -0.073))


-- Without Left, the heading is as it was.
test no_left_no_turn
        covers turned_left > straight:
    when:
        now = turned_left(vector(x: 0.0, y: -1.0), false)
    then:
        straight = (now == vector(x: 0.0, y: -1.0))


-- Turning right turns the heading clockwise.
test right_turns_clockwise
        covers turned_right > right:
    when:
        now = turned_right(vector(x: 0.0, y: -1.0), true)
    then:
        to_the_right = (now.x > 0.0)


-- Without Right, the heading is as it was.
test no_right_no_turn
        covers turned_right > straight:
    when:
        now = turned_right(vector(x: 0.0, y: -1.0), false)
    then:
        straight = (now == vector(x: 0.0, y: -1.0))


-- Thrust adds 340 pixels a second each second along the heading.
test thrust_adds_speed
        covers thrusted > pushing:
    when:
        now = thrusted(vector(x: 0.0, y: 0.0), vector(x: 1.0, y: 0.0), true)
    then:
        along_the_heading = ((now.x > 5.66) and (now.x < 5.67) and (now.y == 0.0))


-- Without thrust, a ship slows by the drag.
test without_thrust_a_ship_slows
        covers thrusted > coasting:
    when:
        now = thrusted(vector(x: 100.0, y: 0.0), vector(x: 0.0, y: -1.0), false)
    then:
        slower = ((now.x > 99.0) and (now.x < 99.01))


-- A ship never flies faster than 430 pixels a second.
test top_speed_caps
        covers capped > too_fast:
    when:
        now = capped(vector(x: 500.0, y: 0.0))
    then:
        at_the_top = (now == vector(x: 430.0, y: 0.0))


-- A ship slower than the top speed keeps its speed.
test slower_than_the_top_is_kept
        covers capped > within:
    when:
        now = capped(vector(x: 300.0, y: 0.0))
    then:
        kept = (now == vector(x: 300.0, y: 0.0))


-- Space fires a shot when the ship may fire.
test space_fires
        covers fire > shooting:
    given:
        mutable game = flying()
    when:
        fire(mutable game, firing())
    then:
        one_shot = (game.shots.count() == 1)
        reloading = (game.since_shot == 0.0)
        held = game.trigger_held


-- Without Space, nothing is fired, and the time since the last shot grows.
test without_space_nothing_fires
        covers fire > holding_fire'1:
    given:
        mutable game = flying()
    when:
        fire(mutable game, nothing_held())
    then:
        no_shot = game.shots.is_empty()
        longer = (game.since_shot > 1.0)
        released = (not game.trigger_held)


-- Space does not fire while the ship may not.
test space_does_not_fire_too_soon
        covers fire > holding_fire'2:
    given:
        mutable game = flying()
        game.since_shot := 0.0
    when:
        fire(mutable game, firing())
    then:
        no_shot = game.shots.is_empty()


-- Down pressed afresh blinks the ship 230 pixels ahead, and the blink starts to recharge.
test down_blinks_the_ship
        covers blink > blinking:
    given:
        mutable game = flying()
    when:
        blink(mutable game, blinking())
    then:
        ahead = (game.ship.at == vector(x: 640.0, y: 170.0))
        recharging = (game.blink_steps == 180)
        held = game.blink_held


-- Without Down, the ship stays, and the blink recharges a step.
test without_down_the_blink_recharges
        covers blink > recharging'1:
    given:
        mutable game = flying()
        game.blink_steps := 60
    when:
        blink(mutable game, nothing_held())
    then:
        stays = (game.ship.at == vector(x: 640.0, y: 400.0))
        a_step_nearer = (game.blink_steps == 59)
        released = (not game.blink_held)


-- Down held from the step before does not blink again.
test down_held_does_not_blink_again
        covers blink > recharging'2:
    given:
        mutable game = flying()
        game.blink_held := true
    when:
        blink(mutable game, blinking())
    then:
        stays = (game.ship.at == vector(x: 640.0, y: 400.0))


-- A ship that is not in the field does not blink.
test a_lost_ship_does_not_blink
        covers blink > recharging'3:
    given:
        mutable game = flying()
        game.flying := false
    when:
        blink(mutable game, blinking())
    then:
        not_charged = (game.blink_steps == 0)


-- A ship whose blink has not recharged does not blink.
test a_blink_must_recharge
        covers blink > recharging'4:
    given:
        mutable game = flying()
        game.blink_steps := 120
    when:
        blink(mutable game, blinking())
    then:
        stays = (game.ship.at == vector(x: 640.0, y: 400.0))
        a_step_nearer = (game.blink_steps == 119)


-- A blinked ship is 230 pixels ahead, across the edge, and guarded for at least half a second.
test a_blinked_ship_wraps_and_is_guarded
        covers blinked:
    given:
        mutable ship = new_ship()
        ship.at := vector(x: 640.0, y: 100.0)
        ship.guarded := 0.0
    when:
        moved = blinked(ship)
    then:
        across = (moved.at == vector(x: 640.0, y: 670.0))
        guarded = (moved.guarded == 0.5)


-- A ship may fire when it is in the field, has fewer than five shots out, and has waited long enough.
test a_ship_may_fire
        covers may_shoot:
    when:
        ready = may_shoot(flying())
    then:
        may = ready


-- Holding Space fires every 0.24 s.
test holding_fires_slowly
        covers reload_time > holding > steady:
    when:
        wait = reload_time(true, gun.plain)
    then:
        slow = (wait == 0.24)


-- A fresh press fires after 0.1 s.
test pressing_fires_quickly
        covers reload_time > pressed:
    when:
        wait = reload_time(false, gun.plain)
    then:
        quick = (wait == 0.1)


-- A shot leaves the ship's nose at 640 pixels a second, for 0.95 s.
test a_shot_leaves_the_nose
        covers shot_from:
    when:
        fired = shot_from(new_ship())
    then:
        at_the_nose = (fired.at == vector(x: 640.0, y: 386.0))
        forward = (fired.velocity == vector(x: 0.0, y: -640.0))
        lasting = (fired.left == 0.95)


-- Drifting moves the shots and the rock.
test drifting_moves_shots_and_rock
        covers drift:
    given:
        mutable game = flying()
        game.shots := [shot(at: vector(x: 100.0, y: 100.0), velocity: vector(x: 60.0, y: 0.0), left: 0.5)]
        game.rocks := [rock(at: vector(x: 200.0, y: 200.0), velocity: vector(x: 0.0, y: 60.0), size: rock_size.large, made_of: material.stone, hits_left: 1)]
    when:
        drift(mutable game)
    then:
        shot_moved = (game.shots[0].at == vector(x: 101.0, y: 100.0))
        rock_moved = (game.rocks[0].at == vector(x: 200.0, y: 201.0))


-- No shots fly on.
test no_shots_fly_on
        covers flown > no_shots:
    when:
        flying = flown([])
    then:
        none = flying.is_empty()


-- A shot with time left flies on.
test a_shot_with_time_left_flies_on
        covers flown > one > lasting:
    when:
        flying = flown([still_shot(10.0, 10.0, 0.5)])
    then:
        flies_on = (flying.count() == 1)


-- A shot whose time is up exactly is gone.
test a_shot_whose_time_is_up_is_gone
        covers flown > one > spent'eq:
    when:
        flying = flown([still_shot(10.0, 10.0, 0.016666666666666666)])
    then:
        gone = flying.is_empty()


-- A shot with less than a step left is gone.
test a_shot_with_less_than_a_step_is_gone
        covers flown > one > spent'lt:
    when:
        flying = flown([still_shot(10.0, 10.0, 0.01)])
    then:
        gone = flying.is_empty()


-- Two shots with time left fly on.
test two_shots_fly_on
        covers flown > one'many > lasting:
    when:
        flying = flown([still_shot(10.0, 10.0, 0.5), still_shot(20.0, 10.0, 0.5)])
    then:
        both = (flying.count() == 2)


-- Of two shots, the one whose time is up is gone.
test of_two_shots_the_spent_one_goes
        covers flown > one'many > spent'eq:
    when:
        flying = flown([still_shot(10.0, 10.0, 0.5), still_shot(20.0, 10.0, 0.016666666666666666)])
    then:
        one_left = (flying.count() == 1)


-- Of two shots, the one with less than a step left is gone.
test of_two_shots_the_nearly_spent_one_goes
        covers flown > one'many > spent'lt:
    when:
        flying = flown([still_shot(10.0, 10.0, 0.5), still_shot(20.0, 10.0, 0.01)])
    then:
        one_left = (flying.count() == 1)


-- No rock drifts.
test no_rock_drifts
        covers drifted > no_rock:
    when:
        moved = drifted([])
    then:
        none = moved.is_empty()


-- A rock drifts across an edge, and comes back at the opposite one.
test a_rock_drifts_across_an_edge
        covers drifted > one:
    when:
        moved = drifted([rock(at: vector(x: 1279.5, y: 10.0), velocity: vector(x: 60.0, y: 0.0), size: rock_size.small, made_of: material.stone, hits_left: 1)])
    then:
        wrapped = (moved[0].at == vector(x: 0.5, y: 10.0))


-- Every rock drifts.
test every_rock_drifts
        covers drifted > one'many:
    when:
        moved = drifted([still_rock(10.0, 10.0, rock_size.small), still_rock(20.0, 10.0, rock_size.small)])
    then:
        both = (moved.count() == 2)


-- With no rock, nothing is shot.
test with_no_rock_nothing_is_shot
        covers shoot_rocks > no_rock:
    given:
        mutable game = flying()
        game.shots := [still_shot(100.0, 100.0, 0.5)]
    when:
        shoot_rocks(mutable game)
    then:
        shot_flies_on = (game.shots.count() == 1)


-- A rock no shot touches stays whole.
test a_rock_no_shot_touches_stays_whole
        covers shoot_rocks > one > missed:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large)]
        game.shots := [still_shot(300.0, 300.0, 0.5)]
    when:
        shoot_rocks(mutable game)
    then:
        whole = (game.rocks.count() == 1)
        no_score = (game.score == 0)


-- A shot that hits a large rock breaks it into two medium ones, scores 25, and is used up.
test a_shot_breaks_a_large_rock
        covers shoot_rocks > one > struck:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large)]
        game.shots := [still_shot(110.0, 100.0, 0.5)]
    when:
        shoot_rocks(mutable game)
    then:
        two_medium = ((game.rocks.count() == 2) and (game.rocks[0].size == rock_size.medium) and (game.rocks[1].size == rock_size.medium))
        scored = (game.score == 25)
        shot_spent = game.shots.is_empty()


-- Rocks no shot touches stay whole.
test rocks_no_shot_touches_stay_whole
        covers shoot_rocks > one'many > missed:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large), still_rock(500.0, 100.0, rock_size.large)]
    when:
        shoot_rocks(mutable game)
    then:
        whole = (game.rocks.count() == 2)


-- Of two rocks, the one a shot touches breaks.
test of_two_rocks_the_one_shot_breaks
        covers shoot_rocks > one'many > struck:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large), still_rock(500.0, 100.0, rock_size.small)]
        game.shots := [still_shot(505.0, 100.0, 0.5)]
    when:
        shoot_rocks(mutable game)
    then:
        small_gone = (game.rocks.count() == 1)
        scored = (game.score == 120)


-- With no shots, nothing touches a rock.
test no_shots_touch_nothing
        covers touched_by > no_shots:
    when:
        touched = touched_by([], still_rock(100.0, 100.0, rock_size.large))
    then:
        untouched = (not touched)


-- A shot inside a rock touches it.
test a_shot_inside_a_rock_touches_it
        covers touched_by > one > hit:
    when:
        touched = touched_by([still_shot(100.0, 130.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        hit = touched


-- A shot outside a rock does not touch it.
test a_shot_outside_a_rock_misses
        covers touched_by > one > passed:
    when:
        touched = touched_by([still_shot(100.0, 150.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        missed = (not touched)


-- The second of two shots touches a rock.
test the_second_shot_touches
        covers touched_by > one'many > hit:
    when:
        touched = touched_by([still_shot(400.0, 400.0, 0.5), still_shot(100.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.small))
    then:
        hit = touched


-- Neither of two shots touches a rock.
test neither_shot_touches
        covers touched_by > one'many > passed:
    when:
        touched = touched_by([still_shot(400.0, 400.0, 0.5), still_shot(500.0, 500.0, 0.5)], still_rock(100.0, 100.0, rock_size.small))
    then:
        missed = (not touched)


-- With no shots, none are missing.
test no_shots_none_missing
        covers missing > no_shots:
    when:
        left = missing([], still_rock(100.0, 100.0, rock_size.large))
    then:
        none = left.is_empty()


-- A shot that hits is used up.
test a_shot_that_hits_is_used_up
        covers missing > one > hit:
    when:
        left = missing([still_shot(100.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        used_up = left.is_empty()


-- A shot that misses flies on.
test a_shot_that_misses_flies_on
        covers missing > one > passed:
    when:
        left = missing([still_shot(300.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        flies_on = (left.count() == 1)


-- Of two shots, the one that hits is used up.
test of_two_shots_the_hit_is_used_up
        covers missing > one'many > hit:
    when:
        left = missing([still_shot(300.0, 100.0, 0.5), still_shot(100.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        one_flies_on = (left == [still_shot(300.0, 100.0, 0.5)])


-- Two shots that miss fly on.
test two_shots_that_miss_fly_on
        covers missing > one'many > passed:
    when:
        left = missing([still_shot(300.0, 100.0, 0.5), still_shot(400.0, 100.0, 0.5)], still_rock(100.0, 100.0, rock_size.large))
    then:
        both = (left.count() == 2)


-- A point counts as within a rock up to a margin past its edge.
test within_reach_counts_the_margin
        covers within_reach:
    when:
        inside = within_reach(vector(x: 100.0, y: 155.0), still_rock(100.0, 100.0, rock_size.large), 14.0)
    then:
        reached = inside


-- Breaking a rock scores its worth, and its pieces join the belt.
test breaking_a_rock_scores_and_leaves_pieces
        covers break_up:
    given:
        mutable game = flying()
    when:
        break_up(mutable game, still_rock(100.0, 100.0, rock_size.medium))
    then:
        scored = (game.score == 60)
        two_small = (game.rocks.count() == 2)


-- A large rock breaks into two medium ones.
test a_large_rock_breaks_in_two
        covers pieces_of > broken.large:
    given:
        mutable game = flying()
    when:
        pieces = pieces_of(mutable game, still_rock(100.0, 100.0, rock_size.large))
    then:
        two_medium = (pieces.count() == 2)
        medium = (pieces[0].size == rock_size.medium)


-- A medium rock breaks into two small ones.
test a_medium_rock_breaks_in_two
        covers pieces_of > broken.medium:
    given:
        mutable game = flying()
    when:
        pieces = pieces_of(mutable game, still_rock(100.0, 100.0, rock_size.medium))
    then:
        two_small = ((pieces.count() == 2) and (pieces[1].size == rock_size.small))


-- A small rock is destroyed.
test a_small_rock_is_destroyed
        covers pieces_of > broken.small:
    given:
        mutable game = flying()
    when:
        pieces = pieces_of(mutable game, still_rock(100.0, 100.0, rock_size.small))
    then:
        nothing = pieces.is_empty()


-- A piece flies off at its size's least speed, or up to half again as fast.
test a_piece_flies_off
        covers piece:
    given:
        mutable game = flying()
    when:
        made = piece(mutable game, vector(x: 10.0, y: 20.0), rock_size.small, material.stone)
    then:
        where_it_broke = (made.at == vector(x: 10.0, y: 20.0))
        fast_enough = ((length(made.velocity) >= 100.0) and (length(made.velocity) <= 150.0))


-- A hit soon after the last goes on the streak, and is worth what the streak has reached.
test a_quick_hit_goes_on_the_streak
        covers score_hit > going_on'lt:
    given:
        mutable game = flying()
        game.streak := 5
        game.since_hit := 30
    when:
        score_hit(mutable game, 120)
    then:
        sixth = (game.streak == 6)
        doubled = (game.score == 240)
        just_now = (game.since_hit == 0)


-- A hit exactly 1.6 s after the last still goes on the streak.
test a_hit_at_the_edge_of_the_window_goes_on
        covers score_hit > going_on'eq:
    given:
        mutable game = flying()
        game.streak := 2
        game.since_hit := 96
    when:
        score_hit(mutable game, 25)
    then:
        third = (game.streak == 3)


-- A hit more than 1.6 s after the last starts a new streak.
test a_slow_hit_starts_a_new_streak
        covers score_hit > ended:
    given:
        mutable game = flying()
        game.streak := 7
        game.since_hit := 97
    when:
        score_hit(mutable game, 60)
    then:
        first = (game.streak == 1)
        alone = (game.score == 60)


-- Sixteen hits and more are worth four times as much.
test sixteen_hits_quadruple
        covers multiplier > fourth:
    when:
        times = multiplier(16)
    then:
        four = (times == 4)


-- The fifteenth hit is worth three times as much.
test fifteen_hits_triple
        covers multiplier > below_fourth'eq > third:
    when:
        times = multiplier(15)
    then:
        three = (times == 3)


-- The eleventh hit is worth three times as much.
test eleven_hits_triple
        covers multiplier > below_fourth'lt > third:
    when:
        times = multiplier(11)
    then:
        three = (times == 3)


-- The tenth hit is worth twice as much.
test ten_hits_double
        covers multiplier > below_fourth'lt > below_third'eq > second:
    when:
        times = multiplier(10)
    then:
        two = (times == 2)


-- The sixth hit is worth twice as much.
test six_hits_double
        covers multiplier > below_fourth'lt > below_third'lt > second:
    when:
        times = multiplier(6)
    then:
        two = (times == 2)


-- The fifth hit is worth what it is worth alone.
test five_hits_single
        covers multiplier > below_fourth'lt > below_third'lt > first'eq:
    when:
        times = multiplier(5)
    then:
        one = (times == 1)


-- The first hit is worth what it is worth alone.
test one_hit_single
        covers multiplier > below_fourth'lt > below_third'lt > first'lt:
    when:
        times = multiplier(1)
    then:
        one = (times == 1)


-- A crystal rock breaks into three pieces of crystal.
test crystal_splits_in_three
        covers split > three:
    given:
        mutable game = flying()
        mutable crystal = still_rock(100.0, 100.0, rock_size.large)
        crystal.made_of := material.crystal
    when:
        pieces = split(mutable game, crystal, rock_size.medium)
    then:
        three = (pieces.count() == 3)
        crystal_still = (pieces.at_number(3).made_of == material.crystal)
        medium = (pieces.at_number(3).size == rock_size.medium)


-- A stone rock breaks into two pieces of stone.
test stone_splits_in_two
        covers split > two:
    given:
        mutable game = flying()
    when:
        pieces = split(mutable game, still_rock(100.0, 100.0, rock_size.medium), rock_size.small)
    then:
        two = (pieces.count() == 2)
        stone_still = (pieces.at_number(2).made_of == material.stone)


-- Crystal is worth double.
test crystal_is_worth_double
        covers worth_times > crystal:
    when:
        times = worth_times(material.crystal)
    then:
        double = (times == 2)


-- Stone is worth what its size is worth.
test stone_is_worth_its_size
        covers worth_times > not_crystal > stone:
    when:
        times = worth_times(material.stone)
    then:
        single = (times == 1)


-- Iron is worth triple.
test iron_is_worth_triple
        covers worth_times > not_crystal > iron:
    when:
        times = worth_times(material.iron)
    then:
        triple = (times == 3)


-- A new iron rock takes two hits.
test iron_takes_two_hits
        covers hits_for > iron:
    when:
        hits = hits_for(material.iron)
    then:
        two = (hits == 2)


-- A new rock of anything else breaks at the first hit.
test crystal_takes_one_hit
        covers hits_for > brittle:
    when:
        hits = hits_for(material.crystal)
    then:
        one = (hits == 1)


-- A roll under the wave's share of iron makes iron.
test a_roll_under_the_iron_share_makes_iron
        covers material_of > ferrous:
    when:
        made_of = material_of(0.09, 0.1)
    then:
        iron = (made_of == material.iron)


-- Crystal comes after iron: with a tenth iron, a roll of 0.27 makes crystal.
test crystal_comes_after_iron
        covers material_of > not_ferrous > crystal:
    when:
        made_of = material_of(0.27, 0.1)
    then:
        crystal = (made_of == material.crystal)


-- Waves 1 and 2 have no iron.
test no_iron_before_wave_three
        covers iron_share > early:
    when:
        share = iron_share(2)
    then:
        none = (share == 0.0)


-- Wave 3 is a tenth iron.
test wave_three_is_a_tenth_iron
        covers iron_share > ferrous'eq:
    when:
        share = iron_share(3)
    then:
        a_tenth = (share == 0.1)


-- Each wave after 3 has four hundredths more iron.
test wave_five_is_eighteen_hundredths_iron
        covers iron_share > ferrous'gt:
    when:
        share = iron_share(5)
    then:
        eighteen = (share == 0.18)


-- From wave 8 on, three tenths of the rocks are iron.
test iron_stops_at_three_tenths
        covers iron_share > ferrous'gt:
    when:
        share = iron_share(20)
    then:
        three_tenths = (share == 0.3)


-- A shot that hits an iron rock with two hits left leaves it in the field with one, and scores nothing.
test a_hit_dents_iron
        covers hit > dented:
    given:
        mutable game = flying()
        mutable iron = still_rock(100.0, 100.0, rock_size.large)
        iron.made_of := material.iron
        iron.hits_left := 2
    when:
        hit(mutable game, iron)
    then:
        still_there = (game.rocks.count() == 1)
        one_left = (game.rocks.at_number(1).hits_left == 1)
        nothing_scored = (game.score == 0)


-- A shot that hits a rock with one hit left breaks it.
test a_last_hit_breaks
        covers hit > broken:
    given:
        mutable game = flying()
    when:
        hit(mutable game, still_rock(100.0, 100.0, rock_size.large))
    then:
        two_pieces = (game.rocks.count() == 2)
        scored = (game.score == 25)


-- A roll under 0.18 makes crystal.
test a_low_roll_makes_crystal
        covers material_of > not_ferrous > crystal:
    when:
        made_of = material_of(0.17, 0.0)
    then:
        crystal = (made_of == material.crystal)


-- A roll of 0.18 or more makes stone.
test a_roll_of_018_makes_stone
        covers material_of > not_ferrous > stone:
    when:
        made_of = material_of(0.18, 0.0)
    then:
        stone = (made_of == material.stone)


-- Large rock is slow and worth 25.
test large_rock_is_worth_25
        covers kind_of > sized.large:
    when:
        kind = kind_of(rock_size.large)
    then:
        worth = (kind.worth == 25)


-- Medium rock is worth 60.
test medium_rock_is_worth_60
        covers kind_of > sized.medium:
    when:
        kind = kind_of(rock_size.medium)
    then:
        worth = (kind.worth == 60)


-- Small rock is fast and worth 120.
test small_rock_is_worth_120
        covers kind_of > sized.small:
    when:
        kind = kind_of(rock_size.small)
    then:
        worth = (kind.worth == 120)


-- Reaching 10,000 points earns another ship, and the next comes at 20,000.
test ten_thousand_earns_a_ship
        covers award_ships > earned'eq:
    given:
        mutable game = flying()
        game.score := 10000
    when:
        award_ships(mutable game)
    then:
        another = (game.spare == 3)
        next_at_twenty = (game.next_extra == 20000)


-- Passing 10,000 points earns another ship.
test passing_ten_thousand_earns_a_ship
        covers award_ships > earned'gt:
    given:
        mutable game = flying()
        game.score := 10060
    when:
        award_ships(mutable game)
    then:
        another = (game.spare == 3)


-- Below 10,000 points, no ship is earned.
test below_ten_thousand_no_ship
        covers award_ships > not_yet:
    given:
        mutable game = flying()
        game.score := 9999
    when:
        award_ships(mutable game)
    then:
        none = (game.spare == 2)


-- A rock that touches an unguarded ship destroys it, and breaks.
test a_rock_destroys_an_unguarded_ship
        covers ram_rocks > exposed'2eq:
    given:
        mutable game = flying()
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    when:
        ram_rocks(mutable game)
    then:
        lost = (not game.flying)
        coming_back = game.coming_back
        broken = (game.rocks.count() == 2)
        scored = (game.score == 25)


-- A ship whose guard has run out is exposed.
test a_ship_past_its_guard_is_exposed
        covers ram_rocks > exposed'2lt:
    given:
        mutable game = flying()
        game.ship.guarded := -1.0
        game.rocks := [still_rock(640.0, 400.0, rock_size.small)]
    when:
        ram_rocks(mutable game)
    then:
        lost = (not game.flying)


-- No rock can hurt a ship that is not in the field.
test no_rock_hurts_a_ship_not_in_the_field
        covers ram_rocks > safe'1:
    given:
        mutable game = flying()
        game.flying := false
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    when:
        ram_rocks(mutable game)
    then:
        whole = (game.rocks.count() == 1)


-- No rock can hurt a new ship while it is guarded.
test no_rock_hurts_a_guarded_ship
        covers ram_rocks > safe'2:
    given:
        mutable game = flying()
        game.ship.guarded := 1.0
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    when:
        ram_rocks(mutable game)
    then:
        still_flying = game.flying
        whole = (game.rocks.count() == 1)


-- With no rock, nothing crashes.
test with_no_rock_nothing_crashes
        covers crash > no_rock:
    given:
        mutable game = flying()
    when:
        crash(mutable game)
    then:
        still_flying = game.flying


-- A rock clear of a ship that is not in the field stays whole.
test a_rock_stays_whole_without_a_ship
        covers crash > one > clear'1:
    given:
        mutable game = flying()
        game.flying := false
        game.rocks := [still_rock(640.0, 400.0, rock_size.large)]
    when:
        crash(mutable game)
    then:
        whole = (game.rocks.count() == 1)


-- A rock away from the ship stays whole.
test a_rock_away_from_the_ship_stays_whole
        covers crash > one > clear'2:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large)]
    when:
        crash(mutable game)
    then:
        whole = (game.rocks.count() == 1)
        still_flying = game.flying


-- A rock on the ship destroys it.
test a_rock_on_the_ship_destroys_it
        covers crash > one > rammed:
    given:
        mutable game = flying()
        game.rocks := [still_rock(650.0, 400.0, rock_size.small)]
    when:
        crash(mutable game)
    then:
        lost = (not game.flying)
        destroyed = game.rocks.is_empty()


-- Only the first rock on the ship destroys it; the second stays whole.
test only_the_first_rock_destroys_the_ship
        covers crash > one'many > clear'1:
    given:
        mutable game = flying()
        game.rocks := [still_rock(640.0, 400.0, rock_size.small), still_rock(645.0, 400.0, rock_size.small)]
    when:
        crash(mutable game)
    then:
        one_left = (game.rocks.count() == 1)
        lost = (not game.flying)


-- Rocks away from the ship stay whole.
test rocks_away_from_the_ship_stay_whole
        covers crash > one'many > clear'2:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large), still_rock(900.0, 100.0, rock_size.large)]
    when:
        crash(mutable game)
    then:
        whole = (game.rocks.count() == 2)


-- The second of two rocks is on the ship, and destroys it.
test the_second_rock_destroys_the_ship
        covers crash > one'many > rammed:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large), still_rock(640.0, 410.0, rock_size.small)]
    when:
        crash(mutable game)
    then:
        lost = (not game.flying)
        one_left = (game.rocks.count() == 1)


-- A lost ship comes back 2 s later when another is left.
test a_lost_ship_comes_back
        covers lose_ship > spare_left:
    given:
        mutable game = flying()
    when:
        lose_ship(mutable game)
    then:
        one_spare = (game.spare == 1)
        coming_back = (game.coming_back and (game.back_in == 2.0))
        not_over = (not game.over)


-- Losing the last ship ends the game.
test losing_the_last_ship_ends_the_game
        covers lose_ship > last:
    given:
        mutable game = flying()
        game.spare := 0
    when:
        lose_ship(mutable game)
    then:
        over = game.over


-- A ship in the field is not brought back.
test a_ship_in_the_field_stays
        covers bring_back > in_the_field:
    given:
        mutable game = flying()
    when:
        bring_back(mutable game)
    then:
        flying = game.flying


-- A lost ship comes back at the centre, guarded, when its time is up exactly.
test a_ship_comes_back_on_time
        covers bring_back > returning > due'eq:
    given:
        mutable game = flying()
        game.flying := false
        game.coming_back := true
        game.back_in := 0.016666666666666666
        game.ship.at := vector(x: 10.0, y: 10.0)
    when:
        bring_back(mutable game)
    then:
        back = (game.flying and (not game.coming_back))
        at_the_centre = (game.ship.at == vector(x: 640.0, y: 400.0))
        guarded = (game.ship.guarded == 3.0)


-- A lost ship whose time is past comes back.
test a_late_ship_comes_back
        covers bring_back > returning > due'lt:
    given:
        mutable game = flying()
        game.flying := false
        game.coming_back := true
        game.back_in := 0.01
    when:
        bring_back(mutable game)
    then:
        back = game.flying


-- A lost ship does not come back before its time.
test a_ship_does_not_come_back_early
        covers bring_back > returning > not_yet:
    given:
        mutable game = flying()
        game.flying := false
        game.coming_back := true
        game.back_in := 1.0
    when:
        bring_back(mutable game)
    then:
        not_back = (not game.flying)
        nearer = (game.back_in < 1.0)


-- When the last rock is gone, the next wave is due 2.5 s later.
test a_cleared_wave_brings_the_next
        covers clear_wave > cleared:
    given:
        mutable game = flying()
    when:
        clear_wave(mutable game)
    then:
        due = (game.wave_due and (game.wave_in == 2.5))


-- While rock is left, no wave is due.
test rock_left_no_wave_due
        covers clear_wave > rock_left'1:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.small)]
    when:
        clear_wave(mutable game)
    then:
        none_due = (not game.wave_due)


-- A wave already on its way is not put off.
test a_wave_on_its_way_is_not_put_off
        covers clear_wave > rock_left'2:
    given:
        mutable game = flying()
        game.wave_due := true
        game.wave_in := 1.0
    when:
        clear_wave(mutable game)
    then:
        as_it_was = (game.wave_in == 1.0)


-- No wave comes while none is due.
test no_wave_comes_while_none_is_due
        covers start_wave_when_due > none_coming:
    given:
        mutable game = flying()
    when:
        start_wave_when_due(mutable game)
    then:
        same_wave = (game.wave == 1)


-- A wave does not come before its time.
test a_wave_does_not_come_early
        covers start_wave_when_due > coming > not_yet:
    given:
        mutable game = new_game(7)
    when:
        start_wave_when_due(mutable game)
    then:
        no_wave = (game.wave == 0)
        nearer = (game.wave_in < 1.5)


-- Wave 1 comes when its time is up exactly, with four large rocks.
test wave_one_comes_on_time
        covers start_wave_when_due > coming > due'eq:
    given:
        mutable game = new_game(7)
        game.wave_in := 0.016666666666666666
    when:
        start_wave_when_due(mutable game)
    then:
        wave_one = (game.wave == 1)
        four_rocks = (game.rocks.count() == 4)
        not_due = (not game.wave_due)


-- A wave whose time is past comes.
test a_late_wave_comes
        covers start_wave_when_due > coming > due'lt:
    given:
        mutable game = new_game(7)
        game.wave_in := 0.01
    when:
        start_wave_when_due(mutable game)
    then:
        wave_one = (game.wave == 1)


-- Each wave has one more large rock than the last, up to fourteen.
test each_wave_has_one_more_rock
        covers rocks_in_wave:
    when:
        first = rocks_in_wave(1)
    then:
        four = (first == 4)
        five_next = (rocks_in_wave(2) == 5)
        fourteen_at_most = (rocks_in_wave(30) == 14)


-- No rocks are made when none are asked for.
test no_new_rocks
        covers new_rocks > none:
    given:
        mutable game = flying()
    when:
        made = new_rocks(mutable game, 0)
    then:
        none = made.is_empty()


-- One new large rock appears at an edge.
test one_new_rock
        covers new_rocks > each:
    given:
        mutable game = flying()
    when:
        made = new_rocks(mutable game, 1)
    then:
        one_large = ((made.count() == 1) and (made[0].size == rock_size.large))
        at_an_edge = ((made[0].at.x == 0.0) or (made[0].at.y == 0.0))


-- New rocks appear clear of the ship.
test new_rocks_are_clear_of_the_ship
        covers new_rocks > each'many:
    given:
        mutable game = flying()
    when:
        made = new_rocks(mutable game, 4)
    then:
        four = (made.count() == 4)
        clear = (distance(made[3].at, game.ship.at) >= 240.0)


-- A low second roll puts the spot on the top edge.
test a_spot_on_the_top_edge
        covers edge_spot > top:
    given:
        mutable game = flying()
        game.dice := dice(state: 1)
    when:
        spot = edge_spot(mutable game)
    then:
        top = (spot.y == 0.0)


-- A second roll of exactly a half puts the spot on the left edge.
test a_half_puts_the_spot_on_the_left
        covers edge_spot > left'eq:
    given:
        mutable game = flying()
        game.dice := dice(state: 112685717)
    when:
        spot = edge_spot(mutable game)
    then:
        left = (spot.x == 0.0)


-- A high second roll puts the spot on the left edge.
test a_spot_on_the_left_edge
        covers edge_spot > left'gt:
    given:
        mutable game = flying()
        game.dice := dice(state: 7)
    when:
        spot = edge_spot(mutable game)
    then:
        left = (spot.x == 0.0)


-- A spot within 240 pixels of the ship moves to the top edge, half the field across.
test a_spot_near_the_ship_moves_across
        covers clear_of > too_close:
    when:
        placed = clear_of(vector(x: 100.0, y: 0.0), vector(x: 100.0, y: 100.0))
    then:
        across = (placed == vector(x: 740.0, y: 0.0))


-- A spot far from the ship stays.
test a_spot_far_from_the_ship_stays
        covers clear_of > far_enough:
    when:
        placed = clear_of(vector(x: 0.0, y: 0.0), vector(x: 640.0, y: 400.0))
    then:
        stays = (placed == vector(x: 0.0, y: 0.0))


-- A low second roll points up.
test a_direction_up
        covers random_direction > upward:
    given:
        mutable game = flying()
        game.dice := dice(state: 1)
    when:
        direction = random_direction(mutable game)
    then:
        up = (direction.y < 0.0)
        of_length_one = ((length(direction) > 0.999999) and (length(direction) < 1.000001))


-- A second roll of exactly a half points down.
test a_half_points_down
        covers random_direction > downward'eq:
    given:
        mutable game = flying()
        game.dice := dice(state: 112685717)
    when:
        direction = random_direction(mutable game)
    then:
        down = (direction.y >= 0.0)


-- A high second roll points down.
test a_direction_down
        covers random_direction > downward'gt:
    given:
        mutable game = flying()
        game.dice := dice(state: 7)
    when:
        direction = random_direction(mutable game)
    then:
        down = (direction.y > 0.0)


-- The dice give the same numbers from the same state, on every machine.
test the_dice_roll_the_same
        covers rolled:
    given:
        mutable game = flying()
        game.dice := dice(state: 1)
    when:
        value = rolled(mutable game)
    then:
        moved_on = (game.dice == dice(state: 48271))
        from_zero_to_one = ((value > 0.0000224) and (value < 0.0000225))


-- A point past an edge comes back at the opposite one.
test a_point_wraps
        covers wrapped:
    when:
        inside = wrapped(vector(x: -10.0, y: 810.0))
    then:
        both_ways = (inside == vector(x: 1270.0, y: 10.0))


-- A position before the start of a side wraps to its end.
test before_the_start_wraps
        covers wrapped_across > beyond.before:
    when:
        inside = wrapped_across(-1.0, 1280.0)
    then:
        at_the_end = (inside == 1279.0)


-- A position at or past the end of a side wraps to its start.
test past_the_end_wraps
        covers wrapped_across > beyond.after:
    when:
        inside = wrapped_across(1280.0, 1280.0)
    then:
        at_the_start = (inside == 0.0)


-- A position on a side stays.
test on_the_side_stays
        covers wrapped_across > beyond.within:
    when:
        inside = wrapped_across(10.0, 1280.0)
    then:
        stays = (inside == 10.0)


-- Vectors add.
test vectors_add
        covers plus:
    when:
        sum = plus(vector(x: 1.0, y: 2.0), vector(x: 3.0, y: 4.0))
    then:
        added = (sum == vector(x: 4.0, y: 6.0))


-- A vector scales.
test a_vector_scales
        covers scaled:
    when:
        product = scaled(vector(x: 1.0, y: -2.0), 3.0)
    then:
        three_times = (product == vector(x: 3.0, y: -6.0))


-- A vector's length is the root of its squares' sum.
test a_vector_has_a_length
        covers length:
    when:
        size = length(vector(x: 3.0, y: 4.0))
    then:
        five = (size == 5.0)


-- A unit vector points the same way.
test a_unit_vector
        covers unit:
    when:
        one = unit(vector(x: 0.0, y: 5.0))
    then:
        down = (one == vector(x: 0.0, y: 1.0))


-- The distance between two points is straight across.
test the_distance_is_straight
        covers distance:
    when:
        apart = distance(vector(x: 1.0, y: 1.0), vector(x: 4.0, y: 5.0))
    then:
        five = (apart == 5.0)


------------------------------------------------------------------------------------------------------------------------
The best ten as a fake store holds them: 1,000 points in first place, down to 100 in tenth.

lines: The stored lines, as list<element_type=string>.
------------------------------------------------------------------------------------------------------------------------
function ten_lines() returns lines:
    return lines = ["kept_score v1 1|1000;1", "kept_score v1 2|900;1", "kept_score v1 3|800;1", "kept_score v1 4|700;1", "kept_score v1 5|600;1", "kept_score v1 6|500;1", "kept_score v1 7|400;1", "kept_score v1 8|300;1", "kept_score v1 9|200;1", "kept_score v1 10|100;1"]


-- Space starts a game, and goes back to the title.
test space_is_go
        covers pressed_go:
    when:
        go = pressed_go([key.left, key.space])
    then:
        space = go
        not_left = (not pressed_go([key.left]))


-- A game is drawn: its rock, its shots, its ship, the score, the wave and the ships left, and the blink bar.
test a_game_is_drawn
        covers draw_game:
    given:
        mutable game = flying()
        game.rocks := [still_rock(100.0, 100.0, rock_size.large)]
        game.shots := [still_shot(300.0, 300.0, 0.5)]
    inject:
            window = fake window(frames: [])
    when:
        draw_game(game)
    then:
        rock_and_shot = (window.circles() == 3)
        ship = (window.lines() == 3)
        standing = window.written().contains("Score 0   Wave 1   Ships 2")
        blink_ready = (window.fills() == 1)


-- When the ship can blink, a bar shows it.
test the_blink_bar_shows_when_ready
        covers draw_blink_bar > ready:
    inject:
            window = fake window(frames: [])
    when:
        draw_blink_bar(flying())
    then:
        a_bar = (window.fills() == 1)


-- No bar shows while there is no ship in the field.
test no_blink_bar_without_a_ship
        covers draw_blink_bar > charging'1:
    given:
        mutable game = flying()
        game.flying := false
    inject:
            window = fake window(frames: [])
    when:
        draw_blink_bar(game)
    then:
        no_bar = (window.fills() == 0)


-- No bar shows while the blink recharges.
test no_blink_bar_while_recharging
        covers draw_blink_bar > charging'2:
    given:
        mutable game = flying()
        game.blink_steps := 60
    inject:
            window = fake window(frames: [])
    when:
        draw_blink_bar(game)
    then:
        no_bar = (window.fills() == 0)


-- With no rock, none is drawn.
test no_rock_is_drawn
        covers draw_rocks > no_rock:
    inject:
            window = fake window(frames: [])
    when:
        draw_rocks([])
    then:
        none = (window.circles() == 0)


-- A rock is drawn as a disc and its core.
test a_rock_is_drawn
        covers draw_rocks > one:
    inject:
            window = fake window(frames: [])
    when:
        draw_rocks([still_rock(100.0, 100.0, rock_size.small)])
    then:
        two_discs = (window.circles() == 2)


-- Every rock is drawn.
test every_rock_is_drawn
        covers draw_rocks > one'many:
    inject:
            window = fake window(frames: [])
    when:
        draw_rocks([still_rock(100.0, 100.0, rock_size.small), still_rock(200.0, 100.0, rock_size.large)])
    then:
        four_discs = (window.circles() == 4)


-- With no shots, none is drawn.
test no_shot_is_drawn
        covers draw_shots > no_shots:
    inject:
            window = fake window(frames: [])
    when:
        draw_shots([])
    then:
        none = (window.circles() == 0)


-- A shot is drawn as a dot.
test a_shot_is_drawn
        covers draw_shots > one:
    inject:
            window = fake window(frames: [])
    when:
        draw_shots([still_shot(10.0, 10.0, 0.5)])
    then:
        one_dot = (window.circles() == 1)


-- Every shot is drawn.
test every_shot_is_drawn
        covers draw_shots > one'many:
    inject:
            window = fake window(frames: [])
    when:
        draw_shots([still_shot(10.0, 10.0, 0.5), still_shot(20.0, 10.0, 0.5)])
    then:
        two_dots = (window.circles() == 2)


-- A ship in the field, not blinked out, is drawn.
test a_ship_in_the_field_is_drawn
        covers draw_ship_if_shown > aboard:
    inject:
            window = fake window(frames: [])
    when:
        draw_ship_if_shown(flying())
    then:
        three_edges = (window.lines() == 3)


-- A ship coming back is not drawn.
test a_ship_coming_back_is_not_drawn
        covers draw_ship_if_shown > unseen'1:
    given:
        mutable game = flying()
        game.flying := false
    inject:
            window = fake window(frames: [])
    when:
        draw_ship_if_shown(game)
    then:
        not_drawn = (window.lines() == 0)


-- A guarded ship blinked out is not drawn.
test a_blinked_out_ship_is_not_drawn
        covers draw_ship_if_shown > unseen'2:
    given:
        mutable game = flying()
        game.ship.guarded := 0.125
    inject:
            window = fake window(frames: [])
    when:
        draw_ship_if_shown(game)
    then:
        not_drawn = (window.lines() == 0)


-- A stone rock is a grey disc with a darker core.
test a_rock_has_a_core
        covers draw_rock > not_blue > grey:
    inject:
            window = fake window(frames: [])
    when:
        draw_rock(still_rock(100.0, 100.0, rock_size.medium))
    then:
        two_discs = (window.circles() == 2)
        grey = ((window.drawn_in(palette.rock) == 1) and (window.drawn_in(palette.rock_core) == 1))


-- An iron rock is rust, with no crack while it has both its hits.
test an_iron_rock_is_rust
        covers draw_rock > not_blue > rust:
    given:
        mutable iron = still_rock(100.0, 100.0, rock_size.medium)
        iron.made_of := material.iron
        iron.hits_left := 2
    inject:
            window = fake window(frames: [])
    when:
        draw_rock(iron)
    then:
        rust = ((window.drawn_in(palette.iron) == 1) and (window.drawn_in(palette.iron_core) == 1))
        no_crack = (window.lines() == 0)


-- An iron rock with both its hits is drawn with no crack.
test a_whole_iron_rock_has_no_crack
        covers draw_crack > whole:
    given:
        mutable iron = still_rock(100.0, 100.0, rock_size.medium)
        iron.made_of := material.iron
        iron.hits_left := 2
    inject:
            window = fake window(frames: [])
    when:
        draw_crack(iron, 100, 100, 30)
    then:
        no_crack = (window.lines() == 0)


-- An iron rock that has been hit is drawn cracked.
test a_hit_iron_rock_is_cracked
        covers draw_crack > cracked:
    given:
        mutable iron = still_rock(100.0, 100.0, rock_size.medium)
        iron.made_of := material.iron
        iron.hits_left := 1
    inject:
            window = fake window(frames: [])
    when:
        draw_crack(iron, 100, 100, 30)
    then:
        crack = (window.lines() == 1)


-- A crystal rock is blue.
test a_crystal_rock_is_blue
        covers draw_rock > blue:
    given:
        mutable crystal = still_rock(100.0, 100.0, rock_size.medium)
        crystal.made_of := material.crystal
    inject:
            window = fake window(frames: [])
    when:
        draw_rock(crystal)
    then:
        blue = ((window.drawn_in(palette.crystal) == 1) and (window.drawn_in(palette.crystal_core) == 1))
        not_grey = (window.drawn_in(palette.rock) == 0)


-- A ship is a triangle.
test a_ship_is_a_triangle
        covers draw_ship:
    inject:
            window = fake window(frames: [])
    when:
        draw_ship(new_ship())
    then:
        three_edges = (window.lines() == 3)


-- An edge is a line.
test an_edge_is_a_line
        covers edge:
    inject:
            window = fake window(frames: [])
    when:
        edge(vector(x: 0.0, y: 0.0), vector(x: 10.0, y: 10.0))
    then:
        one_line = (window.lines() == 1)


-- A guarded ship blinks: drawn and not, four times a second.
test a_guarded_ship_blinks
        covers shown_now > guarded:
    given:
        mutable seen = new_ship()
        mutable hidden = new_ship()
        seen.guarded := 0.25
        hidden.guarded := 0.125
    when:
        drawn = shown_now(seen)
    then:
        blinking = (drawn and (not shown_now(hidden)))


-- A ship whose guard has just run out is drawn.
test a_ship_just_unguarded_is_drawn
        covers shown_now > unguarded'eq:
    given:
        mutable ship = new_ship()
        ship.guarded := 0.0
    when:
        drawn = shown_now(ship)
    then:
        shown = drawn


-- A ship past its guard is drawn.
test a_ship_past_its_guard_is_drawn
        covers shown_now > unguarded'lt:
    given:
        mutable ship = new_ship()
        ship.guarded := -1.0
    when:
        drawn = shown_now(ship)
    then:
        shown = drawn


-- The title screen names the game, says how to play, and shows the best ten.
test the_title_screen
        covers draw_title:
    inject:
            window = fake window(frames: [])
    when:
        draw_title([kept(1, 500)])
    then:
        named = window.written().contains("SHATTERBELT")
        how_to_launch = window.written().contains("Press Space or Enter to launch.")
        best = window.written().contains("1.  500   wave 1")


-- The end of a game says how it ended, and shows the best ten.
test the_standing_screen
        covers draw_standing:
    inject:
            window = fake window(frames: [])
    when:
        draw_standing(summary(score: 500, wave: 2), [kept(1, 500)], optional.some(1), "")
    then:
        over = window.written().contains("GAME OVER")
        how = window.written().contains("Score 500, in wave 2. Press Space or Enter.")
        best = window.written().contains("1.  500   wave 1")


-- With none kept, the best ten is empty.
test no_best_is_drawn
        covers draw_best > none_kept:
    inject:
            window = fake window(frames: [])
    when:
        draw_best([], optional.none, 300)
    then:
        nothing = window.written().is_empty()


-- A kept score is a line of the best ten.
test one_best_is_drawn
        covers draw_best > one:
    inject:
            window = fake window(frames: [])
    when:
        draw_best([kept(1, 700)], optional.none, 300)
    then:
        line = (window.written() == ["1.  700   wave 1"])


-- Every kept score is a line, in order.
test every_best_is_drawn
        covers draw_best > one'many:
    inject:
            window = fake window(frames: [])
    when:
        draw_best([kept(1, 700), kept(2, 600)], optional.none, 300)
    then:
        lines = (window.written() == ["1.  700   wave 1", "2.  600   wave 1"])


-- The place just won stands out.
test the_place_won_stands_out
        covers shade_of > won:
    when:
        shade = shade_of(kept(2, 600), optional.some(2))
    then:
        marked = (shade == palette.marked)


-- Other places are in the usual colour.
test other_places_are_plain
        covers shade_of > others:
    when:
        shade = shade_of(kept(2, 600), optional.some(3))
    then:
        plain = (shade == palette.text)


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


-- The best ten are read, best first.
test the_best_ten_are_read
        covers show_best:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        best = show_best() or fail
    then:
        in_order = (best == full_ten())


-- A kept score that cannot be read leaves the best ten unread.
test an_unreadable_best_ten
        covers show_best > best'fails:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|lots;1"]))
    when:
        best = show_best()
    then:
        failed = (best != result.ok(full_ten()))


-- A score that cannot be compared with the best ten is not kept.
test a_score_is_not_kept_if_the_best_ten_cannot_be_read
        covers keep_score > best'fails:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|lots;1"]))
    when:
        after = keep_score(summary(score: 500, wave: 2))
    then:
        failed = (after != result.ok(standing(best: [], place: optional.none)))


-- A score good enough is kept at its place, and the best ten saved.
test a_good_score_is_kept
        covers keep_score > improved:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        after = keep_score(summary(score: 650, wave: 2)) or fail
    then:
        fifth = (after.place == optional.some(5))
        ten = (after.best.count() == 10)
        saved = (store.read() == result.ok(after.best))


-- A score good enough, when the best ten cannot be saved, is not kept.
test a_good_score_is_lost_if_the_disk_is_full
        covers keep_score > improved > write'fails:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: [], saves: failing))
    when:
        after = keep_score(summary(score: 650, wave: 2))
    then:
        failed = (after != result.ok(standing(best: [kept(1, 650)], place: optional.some(1))))


-- A score not good enough leaves the best ten as they were.
test a_poor_score_is_not_kept
        covers keep_score > unchanged:
    inject:
            pilot = acting.given(player.pilot)
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        after = keep_score(summary(score: 50, wave: 1)) or fail
    then:
        unplaced = (after.place == optional.none)
        unchanged = (after.best == full_ten())


-- A score that beats the tenth best takes a place below the ninth.
test a_score_takes_its_place
        covers placed > kept'2lt:
    when:
        after = placed(full_ten(), summary(score: 650, wave: 2))
    then:
        fifth = (after.place == optional.some(5))
        ten = (after.best.count() == 10)


-- A score that just beats the tenth best takes tenth place.
test a_score_takes_tenth_place
        covers placed > kept'2eq:
    when:
        after = placed(full_ten(), summary(score: 150, wave: 2))
    then:
        tenth = (after.place == optional.some(10))
        replaced = (after.best[9] == kept_score(place: 10, score: 150, wave: 2))


-- A game that scored nothing is not kept, even with room in the best ten.
test nothing_scored_is_not_kept
        covers placed > not_kept'1:
    when:
        after = placed([], summary(score: 0, wave: 1))
    then:
        unplaced = (after.place == optional.none)
        empty = after.best.is_empty()


-- A score that does not beat the tenth best is not kept.
test a_score_below_the_tenth_is_not_kept
        covers placed > not_kept'2:
    when:
        after = placed(full_ten(), summary(score: 100, wave: 1))
    then:
        unplaced = (after.place == optional.none)


-- With none kept, any score is first.
test with_none_kept_a_score_is_first
        covers place_among > none_kept:
    when:
        position = place_among([], 10)
    then:
        first = (position == 1)


-- A score equal to the one kept is placed below it.
test a_tie_is_placed_below
        covers place_among > one > ahead'eq:
    when:
        position = place_among([kept(1, 500)], 500)
    then:
        second = (position == 2)


-- A score below the one kept is placed below it.
test a_lower_score_is_placed_below
        covers place_among > one > ahead'gt:
    when:
        position = place_among([kept(1, 500)], 400)
    then:
        second = (position == 2)


-- A score above the one kept is placed above it.
test a_higher_score_is_placed_above
        covers place_among > one > behind:
    when:
        position = place_among([kept(1, 500)], 600)
    then:
        first = (position == 1)


-- A score tied with the last of two is placed below both.
test a_tie_with_the_last_is_placed_last
        covers place_among > one'many > ahead'eq:
    when:
        position = place_among([kept(1, 500), kept(2, 400)], 400)
    then:
        third = (position == 3)


-- A score below two is placed below both.
test a_score_below_two
        covers place_among > one'many > ahead'gt:
    when:
        position = place_among([kept(1, 500), kept(2, 400)], 300)
    then:
        third = (position == 3)


-- A score between two is placed between them.
test a_score_between_two
        covers place_among > one'many > behind:
    when:
        position = place_among([kept(1, 500), kept(2, 400)], 450)
    then:
        second = (position == 2)


-- Into none kept, a score goes in alone.
test a_score_goes_in_alone
        covers inserted > none_kept:
    when:
        now = inserted([], 1, summary(score: 300, wave: 2))
    then:
        alone = (now == [kept_score(place: 1, score: 300, wave: 2)])


-- A tenth score moved down drops out.
test the_tenth_drops_out
        covers inserted > one > dropped:
    when:
        now = inserted([kept(10, 100)], 10, summary(score: 150, wave: 2))
    then:
        replaced = (now == [kept_score(place: 10, score: 150, wave: 2)])


-- A ninth score moved down becomes tenth.
test the_ninth_becomes_tenth
        covers inserted > one > within'eq:
    when:
        now = inserted([kept(9, 200)], 9, summary(score: 250, wave: 2))
    then:
        moved = (now == [kept_score(place: 9, score: 250, wave: 2), kept(10, 200)])


-- A score above the new one keeps its place.
test a_score_above_keeps_its_place
        covers inserted > one > within'lt:
    when:
        now = inserted([kept(1, 500)], 2, summary(score: 250, wave: 2))
    then:
        kept_first = (now == [kept(1, 500), kept_score(place: 2, score: 250, wave: 2)])


-- Of a full ten, the tenth drops out when a new score goes in.
test of_ten_the_last_drops_out
        covers inserted > one'many > dropped:
    when:
        now = inserted(full_ten(), 5, summary(score: 650, wave: 2))
    then:
        ten = (now.count() == 10)
        last = (now[9] == kept(10, 200))


-- Of two, the second moved down becomes tenth.
test of_two_the_second_becomes_tenth
        covers inserted > one'many > within'eq:
    when:
        now = inserted([kept(8, 300), kept(9, 200)], 8, summary(score: 350, wave: 2))
    then:
        three = (now == [kept_score(place: 8, score: 350, wave: 2), kept(9, 300), kept(10, 200)])


-- Of two above the new score, both keep their places.
test of_two_above_both_stay
        covers inserted > one'many > within'lt:
    when:
        now = inserted([kept(1, 500), kept(2, 400)], 3, summary(score: 350, wave: 2))
    then:
        three = (now.count() == 3)
        new_third = (now[2] == kept_score(place: 3, score: 350, wave: 2))


-- A score above the new place stays.
test a_place_above_stays
        covers moved_down > above:
    when:
        now = moved_down(1, 3)
    then:
        stays = (now == 1)


-- The score at the new place moves down one.
test the_place_taken_moves_down
        covers moved_down > below'eq:
    when:
        now = moved_down(3, 3)
    then:
        down = (now == 4)


-- A score below the new place moves down one.
test a_place_below_moves_down
        covers moved_down > below'gt:
    when:
        now = moved_down(5, 3)
    then:
        down = (now == 6)


------------------------------------------------------------------------------------------------------------------------
A cockpit with a fake window, whose frames hold these keys down, and a clock that moves on a quarter of a second, 15
steps, each frame.

frames: The keys held in each frame, as list<element_type=frame>.

made: The cockpit, as cockpit.
------------------------------------------------------------------------------------------------------------------------
function fake_cockpit(frames) returns made:
    return made = cockpit(window: fake window(frames: frames), clock: fake clock(tick: 250ms), forever: fake forever)


------------------------------------------------------------------------------------------------------------------------
Frames in which the player holds Up and Space: the ship thrusts and fires, and Space goes on past each screen.

count: How many frames, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function thrusting_and_firing(count) returns frames:
    return frames = list.repeated(frame(keys: [key.up, key.space]), count)


------------------------------------------------------------------------------------------------------------------------
Frames in which the player holds Up and Space, then lets go, then presses Space: the scores after a game are shown
until that press.

count: How many frames hold Up and Space, as uint32.

frames: The frames, as list<element_type=frame>.
------------------------------------------------------------------------------------------------------------------------
function thrusting_then_going_on(count) returns frames:
    mutable out = thrusting_and_firing(count)
    out.push(frame())
    out.push(frame(keys: [key.space]))
    return frames = out


-- The best ten, read, are shown on the title screen.
test the_title_shows_the_best_ten
        covers best_or_nothing > read.shown:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        best = best_or_nothing()
    then:
        ten = (best == full_ten())


-- Best ten that cannot be read are not shown, and games play as usual.
test an_unreadable_best_ten_is_not_shown
        covers best_or_nothing > read.unreadable:
    inject:
            onlooker = acting.given(player.onlooker)
            store = best_ten_store(kept: fake store(lines: ["kept_score v1 1|lots;1"]))
    when:
        best = best_or_nothing()
    then:
        none = best.is_empty()


-- A window closed at the title screen ends play there.
test a_window_closed_at_the_title
        covers one_round > closed:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit([])
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        open = one_round()
    then:
        closed = (not open)


-- Space at the title screen launches a game.
test space_at_the_title_launches_a_game
        covers one_round > asked:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit([frame(keys: [key.space])])
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        open = one_round()
    then:
        flown_a_frame = (cockpit.window.frames_shown() == 1)
        then_closed = (not open)


-- A game flown until its last ship is lost keeps its score, and the scores are shown until Space is pressed again.
test a_game_is_flown_to_its_end
        covers one_game > flown.over:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit(thrusting_then_going_on(244))
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        open = one_game()
    then:
        still_open = open
        scores_shown_until_space_again = (cockpit.window.frames_shown() == 245)
        kept_first = (store.read() == result.ok([kept_score(place: 1, score: 1780, wave: 1)]))


-- A window closed during a game ends it, and its score is not kept.
test a_window_closed_during_a_game
        covers one_game > flown.closed:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit(thrusting_and_firing(20))
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        open = one_game()
    then:
        closed = (not open)
        none_kept = (store.read() == result.ok([]))


-- After a game, its score is kept and shown with the best ten, until Space.
test after_a_game_the_score_is_shown
        covers afterwards > kept.done:
    inject:
            pilot = acting.given(player.pilot)
            cockpit = fake_cockpit([frame(), frame(keys: [key.space])])
            store = best_ten_store(kept: fake store(lines: ten_lines()))
    when:
        open = afterwards(summary(score: 650, wave: 2))
    then:
        still_open = open
        shown = cockpit.window.written().contains("Score 650, in wave 2. Press Space or Enter.")
        fifth = cockpit.window.written().contains("5.  650   wave 2")


-- After a game whose score could not be kept, the score is shown alone, and the pilot told why.
test after_a_game_a_score_not_kept_is_shown_alone
        covers afterwards > kept.failed:
    inject:
            pilot = acting.given(player.pilot)
            cockpit = fake_cockpit([frame(), frame(keys: [key.space])])
            store = best_ten_store(kept: fake store(lines: [], saves: failing))
    when:
        open = afterwards(summary(score: 650, wave: 2))
    then:
        still_open = open
        shown = cockpit.window.written().contains("Score 650, in wave 2. Press Space or Enter.")
        alone = (not cockpit.window.written().contains("1.  650   wave 2"))


-- The pilot is told when the best ten could not be read.
test the_pilot_is_told_the_best_ten_could_not_be_read
        covers complaint > why.unreadable:
    when:
        said = complaint(best_ten_error.unreadable(failure: record_failure(key: "1", version: 1, reason: "`lots` is not a score")))
    then:
        told = (said == "The best ten could not be read, so your score was not kept.")


-- The pilot is told when the best ten could not be saved.
test the_pilot_is_told_the_best_ten_could_not_be_saved
        covers complaint > why.unwritable:
    when:
        said = complaint(best_ten_error.unwritable(error: store_error(reason: "the disk is full")))
    then:
        told = (said == "The best ten could not be saved, so your score will not be there next time.")


-- Play ends when the window is closed at the first title screen.
test play_ends_at_the_first_title
        covers play > again:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit([])
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        play()
    then:
        no_frame = (cockpit.window.frames_shown() == 0)


-- Play goes on, game after game, until the window is closed.
test play_goes_on_game_after_game
        covers play > again'many:
    inject:
            onlooker = acting.given(player.onlooker)
            cockpit = fake_cockpit(thrusting_then_going_on(244))
            store = best_ten_store(kept: fake store(lines: []))
            random = fake random(seed: 7)
    when:
        play()
    then:
        every_frame = (cockpit.window.frames_shown() == 246)
        first_game_kept = (store.read() == result.ok([kept_score(place: 1, score: 1780, wave: 1)]))


------------------------------------------------------------------------------------------------------------------------
A pod that does not move.

x: Where it is across, as float64.
y: Where it is down, as float64.
holds: What it holds, as pod_kind.
steps: How many steps it lasts yet, as uint32.

made: The pod, as pod.
------------------------------------------------------------------------------------------------------------------------
function still_pod(x, y, holds, steps) returns made:
    return made = pod(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), holds: holds, steps_left: steps)


------------------------------------------------------------------------------------------------------------------------
A crystal rock that does not move.

x: Where it is across, as float64.
y: Where it is down, as float64.

made: The rock, as rock.
------------------------------------------------------------------------------------------------------------------------
function still_crystal(x, y) returns made:
    mutable crystal = still_rock(x, y, rock_size.small)
    crystal.made_of := material.crystal
    return made = crystal


-- No pod is left to collect.
test no_pod_to_collect
        covers collect_pods > no_pod:
    given:
        mutable game = flying()
    when:
        collect_pods(mutable game)
    then:
        none = game.pods.is_empty()


-- A pod is not collected while the ship is out of the field.
test no_ship_collects_no_pod
        covers collect_pods > one > missed'1:
    given:
        mutable game = flying()
        game.flying := false
        game.pods := [still_pod(640.0, 400.0, pod_kind.shield, 100)]
    when:
        collect_pods(mutable game)
    then:
        left = (game.pods.count() == 1)
        no_shield = (not game.shielded)


-- A pod away from the ship stays.
test a_pod_away_stays
        covers collect_pods > one > missed'2:
    given:
        mutable game = flying()
        game.pods := [still_pod(100.0, 100.0, pod_kind.shield, 100)]
    when:
        collect_pods(mutable game)
    then:
        left = (game.pods.count() == 1)


-- A pod the ship touches is collected.
test a_touched_pod_is_collected
        covers collect_pods > one > touched:
    given:
        mutable game = flying()
        game.pods := [still_pod(660.0, 400.0, pod_kind.shield, 100)]
    when:
        collect_pods(mutable game)
    then:
        gone = game.pods.is_empty()
        shield = game.shielded


-- Of two pods, one away and one at the ship, only the one at the ship is collected.
test only_the_touched_pod_is_collected
        covers collect_pods > one'many > touched:
    given:
        mutable game = flying()
        game.pods := [still_pod(100.0, 100.0, pod_kind.spread, 100), still_pod(640.0, 400.0, pod_kind.rapid, 100)]
    when:
        collect_pods(mutable game)
    then:
        one_left = ((game.pods.count() == 1) and (game.pods.at_number(1).holds == pod_kind.spread))
        rapid = (game.gun == gun.rapid)


-- Two pods away from the ship both stay.
test pods_away_stay
        covers collect_pods > one'many > missed'2:
    given:
        mutable game = flying()
        game.pods := [still_pod(100.0, 100.0, pod_kind.spread, 100), still_pod(1100.0, 100.0, pod_kind.rapid, 100)]
    when:
        collect_pods(mutable game)
    then:
        both = (game.pods.count() == 2)


-- With no ship in the field, two pods both stay.
test no_ship_collects_no_pods
        covers collect_pods > one'many > missed'1:
    given:
        mutable game = flying()
        game.flying := false
        game.pods := [still_pod(640.0, 400.0, pod_kind.spread, 100), still_pod(640.0, 400.0, pod_kind.rapid, 100)]
    when:
        collect_pods(mutable game)
    then:
        both = (game.pods.count() == 2)


-- With no pod, nothing is drawn.
test no_pod_is_drawn
        covers draw_pods > no_pod:
    inject:
            window = fake window(frames: [])
    when:
        draw_pods([])
    then:
        nothing = (window.circles() == 0)


-- A pod is a disc in the colour of what it holds.
test a_pod_is_drawn
        covers draw_pods > one:
    inject:
            window = fake window(frames: [])
    when:
        draw_pods([still_pod(100.0, 100.0, pod_kind.rapid, 100)])
    then:
        rapid = (window.drawn_in(palette.rapid) == 1)


-- Every pod is drawn.
test pods_are_drawn
        covers draw_pods > one'many:
    inject:
            window = fake window(frames: [])
    when:
        draw_pods([still_pod(100.0, 100.0, pod_kind.rapid, 100), still_pod(200.0, 100.0, pod_kind.shield, 100)])
    then:
        two = (window.circles() == 2)


-- A ship with no shield has no line under it.
test no_shield_no_line
        covers draw_shield > bare:
    inject:
            window = fake window(frames: [])
    when:
        draw_shield(flying())
    then:
        nothing = (window.lines() == 0)


-- A ship with a shield has a line under it in the shield's colour.
test a_shield_is_drawn
        covers draw_shield > ringed:
    given:
        mutable game = flying()
        game.shielded := true
    inject:
            window = fake window(frames: [])
    when:
        draw_shield(game)
    then:
        line = (window.drawn_in(palette.shield) == 1)


-- A broken crystal rock leaves a pod when the dice roll under 0.22, flying off at 25 pixels a second, for 540 steps.
test crystal_drops_a_pod
        covers drop_pod > crystal > dropped:
    given:
        mutable game = flying()
    when:
        drop_pod(mutable game, still_crystal(300.0, 200.0))
    then:
        one = (game.pods.count() == 1)
        where_it_was = (game.pods.at_number(1).at == vector(x: 300.0, y: 200.0))
        lasting = (game.pods.at_number(1).steps_left == 540)
        drifting = ((length(game.pods.at_number(1).velocity) > 24.999) and (length(game.pods.at_number(1).velocity) < 25.001))


-- A broken crystal rock leaves nothing when the dice roll 0.22 or more.
test crystal_keeps_its_pod
        covers drop_pod > crystal > kept:
    given:
        mutable game = flying()
        game.dice := dice(state: 22246)
    when:
        drop_pod(mutable game, still_crystal(300.0, 200.0))
    then:
        none = game.pods.is_empty()


-- Broken stone leaves nothing, and does not roll the dice.
test stone_drops_nothing
        covers drop_pod > not_crystal:
    given:
        mutable game = flying()
    when:
        drop_pod(mutable game, still_rock(300.0, 200.0, rock_size.small))
    then:
        none = game.pods.is_empty()
        unrolled = (game.dice.state == 7)


-- A ship in the field that is no longer guarded can be hurt.
test an_unguarded_ship_is_exposed
        covers exposed:
    when:
        open = exposed(flying())
    then:
        exposed = open


-- Without a shield, a hurt ship is lost.
test a_bare_ship_is_lost
        covers hurt > bare:
    given:
        mutable game = flying()
    when:
        hurt(mutable game)
    then:
        lost = (not game.flying)


-- A shield takes the hit: the ship stays, the shield is gone, and nothing hurts the ship for 1 s.
test a_shield_takes_the_hit
        covers hurt > shielded:
    given:
        mutable game = flying()
        game.shielded := true
    when:
        hurt(mutable game)
    then:
        stays = game.flying
        spent = (not game.shielded)
        guarded = (game.ship.guarded == 1.0)


-- Rapid fire has eight shots in flight at most.
test rapid_fire_has_eight
        covers most_in_flight > rapid:
    when:
        most = most_in_flight(gun.rapid)
    then:
        eight = (most == 8)


-- Spread shot has nine shots in flight at most.
test spread_shot_has_nine
        covers most_in_flight > not_rapid > spread:
    when:
        most = most_in_flight(gun.spread)
    then:
        nine = (most == 9)


-- A plain gun has five shots in flight at most.
test a_plain_gun_has_five
        covers most_in_flight > not_rapid > plain:
    when:
        most = most_in_flight(gun.plain)
    then:
        five = (most == 5)


-- A rapid-fire pod is red.
test a_rapid_pod_is_red
        covers pod_colour > rapid:
    when:
        colour = pod_colour(pod_kind.rapid)
    then:
        red = (colour == palette.rapid)


-- A spread-shot pod is green.
test a_spread_pod_is_green
        covers pod_colour > not_rapid > spread:
    when:
        colour = pod_colour(pod_kind.spread)
    then:
        green = (colour == palette.spread)


-- A shield pod is blue.
test a_shield_pod_is_blue
        covers pod_colour > not_rapid > shield:
    when:
        colour = pod_colour(pod_kind.shield)
    then:
        blue = (colour == palette.shield)


-- A roll under a third gives rapid fire.
test a_low_roll_gives_rapid_fire
        covers pod_kind_of > first:
    when:
        holds = pod_kind_of(0.2)
    then:
        rapid = (holds == pod_kind.rapid)


-- A roll of a third exactly gives spread shot.
test a_third_gives_spread_shot
        covers pod_kind_of > not_first'eq > second:
    when:
        holds = pod_kind_of(0.3333333333333333)
    then:
        spread = (holds == pod_kind.spread)


-- A roll between a third and two thirds gives spread shot.
test a_middle_roll_gives_spread_shot
        covers pod_kind_of > not_first'gt > second:
    when:
        holds = pod_kind_of(0.5)
    then:
        spread = (holds == pod_kind.spread)


-- A roll of two thirds exactly gives a shield.
test two_thirds_gives_a_shield
        covers pod_kind_of > not_first'gt > third'eq:
    when:
        holds = pod_kind_of(0.6666666666666666)
    then:
        shield = (holds == pod_kind.shield)


-- A roll over two thirds gives a shield.
test a_high_roll_gives_a_shield
        covers pod_kind_of > not_first'gt > third'gt:
    when:
        holds = pod_kind_of(0.9)
    then:
        shield = (holds == pod_kind.shield)


-- With no pod, none moves.
test no_pod_moves
        covers pods_on > no_pod:
    when:
        lasting = pods_on([])
    then:
        none = lasting.is_empty()


-- A pod drifts a step on, with a step fewer to last.
test a_pod_drifts
        covers pods_on > one > drifting:
    when:
        lasting = pods_on([pod(at: vector(x: 100.0, y: 100.0), velocity: vector(x: 60.0, y: 0.0), holds: pod_kind.rapid, steps_left: 540)])
    then:
        moved = (lasting.at_number(1).at == vector(x: 101.0, y: 100.0))
        older = (lasting.at_number(1).steps_left == 539)


-- A pod in its last step is gone.
test a_pod_runs_out
        covers pods_on > one > gone:
    when:
        lasting = pods_on([still_pod(100.0, 100.0, pod_kind.rapid, 1)])
    then:
        gone = lasting.is_empty()


-- Of two pods, the one in its last step is gone and the other drifts on.
test pods_run_out_one_by_one
        covers pods_on > one'many > gone:
    when:
        lasting = pods_on([still_pod(100.0, 100.0, pod_kind.rapid, 5), still_pod(200.0, 100.0, pod_kind.shield, 1)])
    then:
        one_left = ((lasting.count() == 1) and (lasting.at_number(1).holds == pod_kind.rapid))


-- Two pods both drift on.
test pods_drift
        covers pods_on > one'many > drifting:
    when:
        lasting = pods_on([still_pod(100.0, 100.0, pod_kind.rapid, 5), still_pod(200.0, 100.0, pod_kind.shield, 5)])
    then:
        both = (lasting.count() == 2)


-- With rapid fire, a ship holding Space fires every 0.075 s.
test rapid_fire_waits_less
        covers reload_time > holding > rapid:
    when:
        wait = reload_time(true, gun.rapid)
    then:
        rapid = (wait == 0.075)


-- A shield pod gives the ship a shield, and leaves its gun as it was.
test a_shield_pod_gives_a_shield
        covers take > shield:
    given:
        mutable game = flying()
    when:
        take(mutable game, pod_kind.shield)
    then:
        shield = game.shielded
        plain = (game.gun == gun.plain)


-- A rapid-fire pod gives rapid fire for 600 steps.
test a_rapid_pod_gives_rapid_fire
        covers take > power > rapid:
    given:
        mutable game = flying()
    when:
        take(mutable game, pod_kind.rapid)
    then:
        rapid = (game.gun == gun.rapid)
        ten_seconds = (game.power_steps == 600)


-- A spread-shot pod gives spread shot in place of rapid fire, for 600 steps from now.
test a_spread_pod_replaces_rapid_fire
        covers take > power > spread:
    given:
        mutable game = flying()
        game.gun := gun.rapid
        game.power_steps := 20
    when:
        take(mutable game, pod_kind.spread)
    then:
        spread = (game.gun == gun.spread)
        ten_seconds = (game.power_steps == 600)


-- A ship turned by a quarter turn clockwise, pointing up, points right.
test a_quarter_turn_clockwise
        covers turned_by:
    when:
        turned = turned_by(new_ship(), 0.0, 1.0)
    then:
        right = (turned.heading == vector(x: 1.0, y: 0.0))


-- Spread shot fires three shots, 0.2 radians apart, the middle one straight ahead.
test spread_shot_fires_three
        covers volley > spread:
    when:
        fired = volley(new_ship(), gun.spread)
    then:
        three = (fired.count() == 3)
        straight = (fired.at_number(2).velocity == vector(x: 0.0, y: -640.0))
        left = (fired.at_number(1).velocity.x < -127.0)
        right = (fired.at_number(3).velocity.x > 127.0)


-- A plain gun fires one shot straight ahead.
test a_plain_gun_fires_one
        covers volley > straight:
    when:
        fired = volley(new_ship(), gun.plain)
    then:
        one = (fired.count() == 1)


-- Spread shot fires three at once.
test spread_shot_is_three
        covers volley_size > three:
    when:
        size = volley_size(gun.spread)
    then:
        three = (size == 3)


-- Any other gun fires one at a time.
test rapid_fire_is_one
        covers volley_size > one:
    when:
        size = volley_size(gun.rapid)
    then:
        one = (size == 1)


-- A power with steps to go lasts a step less.
test a_power_lasts
        covers wear_off > lasting:
    given:
        mutable game = flying()
        game.gun := gun.rapid
        game.power_steps := 10
    when:
        wear_off(mutable game)
    then:
        still_rapid = (game.gun == gun.rapid)
        nine = (game.power_steps == 9)


-- A power in its last step wears off.
test a_power_wears_off
        covers wear_off > worn:
    given:
        mutable game = flying()
        game.gun := gun.spread
        game.power_steps := 1
    when:
        wear_off(mutable game)
    then:
        plain = (game.gun == gun.plain)


------------------------------------------------------------------------------------------------------------------------
A drone that does not move, ready to fire in 30 steps.

x: Where it is across, as float64.
y: Where it is down, as float64.
hunter: Whether it is a hunter, as boolean.

made: The drone, as drone.
------------------------------------------------------------------------------------------------------------------------
function still_drone(x, y, hunter) returns made:
    return made = drone(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), hunter: hunter, fire_steps: 30)


------------------------------------------------------------------------------------------------------------------------
A game in wave 1 with one rock resting in a far corner, so that no wave is due, and a drone due within a step.

started: The game, as game.
------------------------------------------------------------------------------------------------------------------------
function drone_due() returns started:
    mutable game = flying()
    game.rocks := [still_rock(1200.0, 740.0, rock_size.small)]
    game.drone_in := 0.01
    return started = game


-- A hunter fires towards the ship, missing it by no more than the wave allows.
test a_hunter_aims_at_the_ship
        covers aim > hunting:
    given:
        mutable game = flying()
    when:
        direction = aim(mutable game, still_drone(100.0, 400.0, true))
    then:
        towards_the_ship = (direction.x > 0.9)
        within_the_miss = ((direction.y > -0.39) and (direction.y < 0.39))


-- A large drone fires in a random direction.
test a_large_drone_fires_anywhere
        covers aim > anywhere'1:
    given:
        mutable game = flying()
    when:
        direction = aim(mutable game, still_drone(100.0, 400.0, false))
    then:
        one_long = ((length(direction) > 0.9999) and (length(direction) < 1.0001))


-- A hunter fires in a random direction while no ship is in the field.
test a_hunter_with_no_ship_fires_anywhere
        covers aim > anywhere'2:
    given:
        mutable game = flying()
        game.flying := false
    when:
        direction = aim(mutable game, still_drone(100.0, 400.0, true))
    then:
        one_long = ((length(direction) > 0.9999) and (length(direction) < 1.0001))


-- A drone shot down scores its worth, and leaves a pod where it was when the dice roll under a half.
test a_downed_drone_drops_a_pod
        covers down > dropped:
    given:
        mutable game = flying()
    when:
        down(mutable game, still_drone(300.0, 200.0, false))
    then:
        worth = (game.score == 250)
        pod = ((game.pods.count() == 1) and (game.pods.at_number(1).at == vector(x: 300.0, y: 200.0)))


-- A downed drone leaves nothing when the dice roll a half or more.
test a_downed_drone_keeps_its_pod
        covers down > kept:
    given:
        mutable game = flying()
        game.dice := dice(state: 22246)
    when:
        down(mutable game, still_drone(300.0, 200.0, true))
    then:
        worth = (game.score == 700)
        none = game.pods.is_empty()


-- With no drone, nothing is drawn.
test no_drone_is_drawn
        covers draw_drones > no_drone:
    inject:
            window = fake window(frames: [])
    when:
        draw_drones([])
    then:
        nothing = (window.circles() == 0)


-- A drone is a red disc.
test a_drone_is_drawn_red
        covers draw_drones > one:
    inject:
            window = fake window(frames: [])
    when:
        draw_drones([still_drone(100.0, 100.0, false)])
    then:
        red = (window.drawn_in(palette.drone) == 1)


-- Every drone is drawn.
test drones_are_drawn
        covers draw_drones > one'many:
    inject:
            window = fake window(frames: [])
    when:
        draw_drones([still_drone(100.0, 100.0, false), still_drone(300.0, 100.0, true)])
    then:
        two = (window.drawn_in(palette.drone) == 2)


-- With no drone's shot, nothing is drawn.
test no_zap_is_drawn
        covers draw_zaps > no_zap:
    inject:
            window = fake window(frames: [])
    when:
        draw_zaps([])
    then:
        nothing = (window.circles() == 0)


-- A drone's shot is a red dot.
test a_zap_is_drawn_red
        covers draw_zaps > one:
    inject:
            window = fake window(frames: [])
    when:
        draw_zaps([still_shot(100.0, 100.0, 1.0)])
    then:
        red = (window.drawn_in(palette.drone) == 1)


-- Every drone's shot is drawn.
test zaps_are_drawn
        covers draw_zaps > one'many:
    inject:
            window = fake window(frames: [])
    when:
        draw_zaps([still_shot(100.0, 100.0, 1.0), still_shot(200.0, 100.0, 1.0)])
    then:
        two = (window.drawn_in(palette.drone) == 2)


-- A drone over the field that has waited long enough fires, and waits 1.3 s again.
test a_ready_drone_fires
        covers drone_fire > firing:
    given:
        mutable game = flying()
        mutable one = still_drone(100.0, 300.0, false)
        one.fire_steps := 0
    when:
        ready = drone_fire(mutable game, one)
    then:
        fired = (game.zaps.count() == 1)
        reloaded = (ready.fire_steps == 78)


-- A drone that has not waited long enough holds its fire.
test a_drone_waits_to_fire
        covers drone_fire > holding'1:
    given:
        mutable game = flying()
        mutable one = still_drone(100.0, 300.0, false)
        one.fire_steps := 5
    when:
        ready = drone_fire(mutable game, one)
    then:
        held = game.zaps.is_empty()


-- A drone just at the left edge holds its fire.
test a_drone_on_the_left_edge_holds_fire
        covers drone_fire > holding'2eq:
    given:
        mutable game = flying()
        mutable one = still_drone(0.0, 300.0, false)
        one.fire_steps := 0
    when:
        ready = drone_fire(mutable game, one)
    then:
        held = game.zaps.is_empty()


-- A drone left of the field holds its fire.
test a_drone_left_of_the_field_holds_fire
        covers drone_fire > holding'2lt:
    given:
        mutable game = flying()
        mutable one = still_drone(-10.0, 300.0, false)
        one.fire_steps := 0
    when:
        ready = drone_fire(mutable game, one)
    then:
        held = game.zaps.is_empty()


-- A drone at or past the right edge holds its fire.
test a_drone_right_of_the_field_holds_fire
        covers drone_fire > holding'3:
    given:
        mutable game = flying()
        mutable one = still_drone(1280.0, 300.0, false)
        one.fire_steps := 0
    when:
        ready = drone_fire(mutable game, one)
    then:
        held = game.zaps.is_empty()


-- Wave 1 waits 13 to 22 s for a drone.
test wave_one_waits_thirteen_to_twenty_two_seconds
        covers drone_wait:
    given:
        mutable game = flying()
    when:
        wait = drone_wait(mutable game)
    then:
        in_range = ((wait >= 13.0) and (wait <= 22.0))


-- From wave 11 on, a wave waits 0.45 of that: 5.85 to 9.9 s.
test later_waves_wait_less
        covers drone_wait:
    given:
        mutable game = flying()
        game.wave := 20
    when:
        wait = drone_wait(mutable game)
    then:
        in_range = ((wait >= 5.85) and (wait <= 9.9))


-- With no drone, none flies.
test no_drone_flies
        covers fly_drones > no_drone:
    given:
        mutable game = flying()
        game.drones := []
    when:
        fly_drones(mutable game)
    then:
        none = game.drones.is_empty()


-- A drone moves a step across, a step nearer firing.
test a_drone_crosses
        covers fly_drones > one > across'1gt:
    given:
        mutable game = flying()
        game.drones := [drone(at: vector(x: 100.0, y: 300.0), velocity: vector(x: 120.0, y: 0.0), hunter: false, fire_steps: 30)]
    when:
        fly_drones(mutable game)
    then:
        moved = (game.drones.at_number(1).at == vector(x: 102.0, y: 300.0))
        nearer = (game.drones.at_number(1).fire_steps == 29)


-- A drone 40 pixels beyond the left side is still there.
test a_drone_just_beyond_the_left_stays
        covers fly_drones > one > across'1eq:
    given:
        mutable game = flying()
        game.drones := [still_drone(-40.0, 300.0, false)]
    when:
        fly_drones(mutable game)
    then:
        there = (game.drones.count() == 1)


-- A drone more than 40 pixels beyond the left side is gone.
test a_drone_past_the_left_is_gone
        covers fly_drones > one > gone'1:
    given:
        mutable game = flying()
        game.drones := [still_drone(-41.0, 300.0, false)]
    when:
        fly_drones(mutable game)
    then:
        gone = game.drones.is_empty()


-- A drone more than 40 pixels beyond the right side is gone.
test a_drone_past_the_right_is_gone
        covers fly_drones > one > gone'2:
    given:
        mutable game = flying()
        game.drones := [still_drone(1321.0, 300.0, false)]
    when:
        fly_drones(mutable game)
    then:
        gone = game.drones.is_empty()


-- Two drones 40 pixels beyond the left side are both still there.
test drones_just_beyond_the_left_stay
        covers fly_drones > one'many > across'1eq:
    given:
        mutable game = flying()
        game.drones := [still_drone(-40.0, 300.0, false), still_drone(-40.0, 500.0, true)]
    when:
        fly_drones(mutable game)
    then:
        both = (game.drones.count() == 2)


-- Two drones over the field both cross on.
test drones_cross
        covers fly_drones > one'many > across'1gt:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 300.0, false), still_drone(200.0, 500.0, true)]
    when:
        fly_drones(mutable game)
    then:
        both = (game.drones.count() == 2)


-- Of two drones, the one past the left side is gone.
test drones_past_the_left_are_gone
        covers fly_drones > one'many > gone'1:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 300.0, false), still_drone(-41.0, 500.0, true)]
    when:
        fly_drones(mutable game)
    then:
        one_left = (game.drones.count() == 1)


-- Of two drones, the one past the right side is gone.
test drones_past_the_right_are_gone
        covers fly_drones > one'many > gone'2:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 300.0, false), still_drone(1321.0, 500.0, true)]
    when:
        fly_drones(mutable game)
    then:
        one_left = (game.drones.count() == 1)


-- Waves 1 and 2 send no hunter.
test no_hunter_before_wave_three
        covers hunter_share > early:
    when:
        share = hunter_share(2)
    then:
        right = (share == 0.0)


-- Wave 3 sends a hunter for a fifth of its drones.
test wave_three_sends_a_fifth_hunters
        covers hunter_share > hunting'eq:
    when:
        share = hunter_share(3)
    then:
        right = (share == 0.2)


-- Each wave after 3 sends eight hundredths more hunters.
test wave_five_sends_more_hunters
        covers hunter_share > hunting'gt:
    when:
        share = hunter_share(5)
    then:
        right = (share == 0.36)


-- At most seven tenths of drones are hunters.
test hunters_stop_at_seven_tenths
        covers hunter_share > hunting'gt:
    when:
        share = hunter_share(20)
    then:
        right = (share == 0.7)


-- A hunter is small, fast, worth 700, and fires every second.
test a_hunter_is_small_fast_and_worth_700
        covers kind_of_drone > hunting:
    when:
        kind = kind_of_drone(true)
    then:
        hunter = ((kind.radius == 11.0) and (kind.speed == 165.0) and (kind.worth == 700) and (kind.reload == 60))


-- A large drone is worth 250, and fires every 1.3 s.
test a_large_drone_is_worth_250
        covers kind_of_drone > large:
    when:
        kind = kind_of_drone(false)
    then:
        large = ((kind.radius == 20.0) and (kind.speed == 110.0) and (kind.worth == 250) and (kind.reload == 78))


-- A drone comes in from the left, 30 pixels beyond it, flying right, and fires after 0.8 s.
test a_drone_comes_from_the_left
        covers new_drone > from_left:
    given:
        mutable game = flying()
    when:
        made = new_drone(mutable game)
    then:
        left = (made.at.x == -30.0)
        rightwards = (made.velocity == vector(x: 110.0, y: 0.0))
        high_enough = ((made.at.y >= 120.0) and (made.at.y <= 680.0))
        first_shot = (made.fire_steps == 48)
        large = (not made.hunter)


-- A drone comes in from the right, flying left, for a roll over a half.
test a_drone_comes_from_the_right
        covers new_drone > from_right'gt:
    given:
        mutable game = flying()
        game.dice := dice(state: 3)
    when:
        made = new_drone(mutable game)
    then:
        right = (made.at.x == 1310.0)
        leftwards = (made.velocity == vector(x: -110.0, y: 0.0))


-- A roll of a half exactly sends a drone from the right.
test a_roll_of_a_half_sends_a_drone_from_the_right
        covers new_drone > from_right'eq:
    given:
        mutable game = flying()
        game.dice := dice(state: 1502142032)
    when:
        made = new_drone(mutable game)
    then:
        right = (made.at.x == 1310.0)


-- A new pod is where it was left, drifts at 25 pixels a second, and lasts 9 s.
test a_new_pod_drifts_off
        covers new_pod:
    given:
        mutable game = flying()
    when:
        made = new_pod(mutable game, vector(x: 10.0, y: 20.0))
    then:
        there = (made.at == vector(x: 10.0, y: 20.0))
        lasting = (made.steps_left == 540)


-- With no drone, nothing rams the ship.
test no_drone_rams
        covers ram_drones > no_drone:
    given:
        mutable game = flying()
    when:
        ram_drones(mutable game)
    then:
        flying = game.flying


-- A drone on a guarded ship does not hurt it.
test a_guarded_ship_survives_a_drone
        covers ram_drones > one > clear'1:
    given:
        mutable game = flying()
        game.ship.guarded := 1.0
        game.drones := [still_drone(640.0, 400.0, false)]
    when:
        ram_drones(mutable game)
    then:
        flying = game.flying
        still_there = (game.drones.count() == 1)


-- A drone away from the ship does not hurt it.
test a_drone_away_does_not_ram
        covers ram_drones > one > clear'2:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 100.0, false)]
    when:
        ram_drones(mutable game)
    then:
        flying = game.flying


-- A drone that touches the ship destroys it, and is downed, as if shot.
test a_drone_rams_the_ship
        covers ram_drones > one > rammed:
    given:
        mutable game = flying()
        game.drones := [still_drone(650.0, 400.0, false)]
    when:
        ram_drones(mutable game)
    then:
        lost = (not game.flying)
        downed = game.drones.is_empty()
        worth = (game.score == 250)


-- Two drones on a guarded ship do not hurt it.
test guarded_ship_survives_drones
        covers ram_drones > one'many > clear'1:
    given:
        mutable game = flying()
        game.ship.guarded := 1.0
        game.drones := [still_drone(640.0, 400.0, false), still_drone(640.0, 410.0, true)]
    when:
        ram_drones(mutable game)
    then:
        flying = game.flying


-- Two drones away from the ship do not hurt it.
test drones_away_do_not_ram
        covers ram_drones > one'many > clear'2:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 100.0, false), still_drone(200.0, 100.0, true)]
    when:
        ram_drones(mutable game)
    then:
        flying = game.flying


-- Of two drones, the one on the ship destroys it.
test the_second_drone_rams_the_ship
        covers ram_drones > one'many > rammed:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 100.0, false), still_drone(640.0, 400.0, true)]
    when:
        ram_drones(mutable game)
    then:
        lost = (not game.flying)
        one_left = (game.drones.count() == 1)


-- No drone comes while one is in the field.
test no_second_drone
        covers send_drone > busy'1:
    given:
        mutable game = drone_due()
        game.drones := [still_drone(100.0, 100.0, false)]
    when:
        send_drone(mutable game)
    then:
        one = (game.drones.count() == 1)


-- No drone comes while a wave is on its way.
test no_drone_between_waves
        covers send_drone > busy'2:
    given:
        mutable game = drone_due()
        game.wave_due := true
    when:
        send_drone(mutable game)
    then:
        none = game.drones.is_empty()


-- No drone comes while no rock is in the field.
test no_drone_without_rock
        covers send_drone > busy'3:
    given:
        mutable game = drone_due()
        game.rocks := []
    when:
        send_drone(mutable game)
    then:
        none = game.drones.is_empty()


-- No drone comes before its time.
test a_drone_waits_its_time
        covers send_drone > waiting > not_yet:
    given:
        mutable game = drone_due()
        game.drone_in := 5.0
    when:
        send_drone(mutable game)
    then:
        none = game.drones.is_empty()
        a_step_nearer = ((game.drone_in > 4.98) and (game.drone_in < 4.99))


-- A drone comes when its time is up exactly, and the wave waits again for the next.
test a_drone_comes_on_time
        covers send_drone > waiting > due'eq:
    given:
        mutable game = drone_due()
        game.drone_in := 0.016666666666666666
    when:
        send_drone(mutable game)
    then:
        one = (game.drones.count() == 1)
        waits_again = (game.drone_in >= 13.0)


-- A drone whose time is past comes.
test a_late_drone_comes
        covers send_drone > waiting > due'lt:
    given:
        mutable game = drone_due()
    when:
        send_drone(mutable game)
    then:
        one = (game.drones.count() == 1)


-- With no drone, nothing is shot down.
test no_drone_to_shoot
        covers shoot_drones > no_drone:
    given:
        mutable game = flying()
    when:
        shoot_drones(mutable game)
    then:
        nothing = (game.score == 0)


-- A shot away from a drone leaves it.
test a_shot_misses_a_drone
        covers shoot_drones > one > missed:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 100.0, false)]
        game.shots := [still_shot(300.0, 100.0, 0.5)]
    when:
        shoot_drones(mutable game)
    then:
        there = (game.drones.count() == 1)
        flying_on = (game.shots.count() == 1)


-- A shot on a drone downs it, and is used up.
test a_shot_downs_a_drone
        covers shoot_drones > one > struck:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 100.0, false)]
        game.shots := [still_shot(110.0, 100.0, 0.5)]
    when:
        shoot_drones(mutable game)
    then:
        downed = game.drones.is_empty()
        spent = game.shots.is_empty()
        worth = (game.score == 250)


-- Shots away from two drones leave both.
test shots_miss_drones
        covers shoot_drones > one'many > missed:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 100.0, false), still_drone(200.0, 100.0, true)]
        game.shots := [still_shot(300.0, 300.0, 0.5)]
    when:
        shoot_drones(mutable game)
    then:
        both = (game.drones.count() == 2)


-- Of two drones, the one a shot touches is downed.
test a_shot_downs_one_of_two_drones
        covers shoot_drones > one'many > struck:
    given:
        mutable game = flying()
        game.drones := [still_drone(100.0, 100.0, false), still_drone(200.0, 100.0, true)]
        game.shots := [still_shot(200.0, 100.0, 0.5)]
    when:
        shoot_drones(mutable game)
    then:
        one_left = ((game.drones.count() == 1) and (not game.drones.at_number(1).hunter))
        worth = (game.score == 700)


-- With no shot, none is near.
test no_shot_is_near
        covers shot_near > no_shots:
    when:
        near = shot_near([], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = (not near)


-- A shot within reach is near.
test a_close_shot_is_near
        covers shot_near > one > close:
    when:
        near = shot_near([still_shot(105.0, 100.0, 0.5)], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = near


-- A shot out of reach is not near.
test a_far_shot_is_not_near
        covers shot_near > one > far:
    when:
        near = shot_near([still_shot(200.0, 100.0, 0.5)], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = (not near)


-- Of two shots, the second within reach, one is near.
test one_of_two_shots_is_near
        covers shot_near > one'many > close:
    when:
        near = shot_near([still_shot(200.0, 100.0, 0.5), still_shot(105.0, 100.0, 0.5)], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = near


-- Two shots out of reach are not near.
test neither_of_two_shots_is_near
        covers shot_near > one'many > far:
    when:
        near = shot_near([still_shot(200.0, 100.0, 0.5), still_shot(300.0, 100.0, 0.5)], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = (not near)


-- With no shot, none is kept.
test no_shot_is_kept
        covers shots_away > no_shots:
    when:
        left = shots_away([], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = (left.count() == 0)


-- A shot within reach is not kept.
test a_close_shot_is_not_kept
        covers shots_away > one > close:
    when:
        left = shots_away([still_shot(105.0, 100.0, 0.5)], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = (left.count() == 0)


-- A shot out of reach is kept.
test a_far_shot_is_kept
        covers shots_away > one > far:
    when:
        left = shots_away([still_shot(200.0, 100.0, 0.5)], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = (left.count() == 1)


-- Of two shots, the one within reach goes.
test of_two_shots_the_close_one_goes
        covers shots_away > one'many > close:
    when:
        left = shots_away([still_shot(200.0, 100.0, 0.5), still_shot(105.0, 100.0, 0.5)], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = (left.count() == 1)


-- Two shots out of reach are both kept.
test two_far_shots_are_kept
        covers shots_away > one'many > far:
    when:
        left = shots_away([still_shot(200.0, 100.0, 0.5), still_shot(300.0, 100.0, 0.5)], vector(x: 100.0, y: 100.0), 20.0)
    then:
        right = (left.count() == 2)


-- With no drone's shot, nothing hurts the ship.
test no_zap_hurts
        covers zap_ship > no_zap:
    given:
        mutable game = flying()
    when:
        zap_ship(mutable game)
    then:
        flying = game.flying


-- A drone's shot on a guarded ship does not hurt it, and flies on.
test a_zap_on_a_guarded_ship
        covers zap_ship > one > missed'1:
    given:
        mutable game = flying()
        game.ship.guarded := 1.0
        game.zaps := [still_shot(640.0, 400.0, 1.0)]
    when:
        zap_ship(mutable game)
    then:
        flying = game.flying
        flies_on = (game.zaps.count() == 1)


-- A drone's shot away from the ship misses it.
test a_zap_away_misses
        covers zap_ship > one > missed'2:
    given:
        mutable game = flying()
        game.zaps := [still_shot(100.0, 400.0, 1.0)]
    when:
        zap_ship(mutable game)
    then:
        flying = game.flying


-- A drone's shot that touches the ship destroys it, and is used up.
test a_zap_destroys_the_ship
        covers zap_ship > one > struck:
    given:
        mutable game = flying()
        game.zaps := [still_shot(645.0, 400.0, 1.0)]
    when:
        zap_ship(mutable game)
    then:
        lost = (not game.flying)
        spent = game.zaps.is_empty()


-- Two drone's shots on a guarded ship do not hurt it.
test zaps_on_a_guarded_ship
        covers zap_ship > one'many > missed'1:
    given:
        mutable game = flying()
        game.ship.guarded := 1.0
        game.zaps := [still_shot(640.0, 400.0, 1.0), still_shot(641.0, 400.0, 1.0)]
    when:
        zap_ship(mutable game)
    then:
        flying = game.flying


-- Two drone's shots away from the ship miss it.
test zaps_away_miss
        covers zap_ship > one'many > missed'2:
    given:
        mutable game = flying()
        game.zaps := [still_shot(100.0, 400.0, 1.0), still_shot(200.0, 400.0, 1.0)]
    when:
        zap_ship(mutable game)
    then:
        flying = game.flying


-- Of two drone's shots, the one on the ship destroys it.
test the_second_zap_destroys_the_ship
        covers zap_ship > one'many > struck:
    given:
        mutable game = flying()
        game.zaps := [still_shot(100.0, 400.0, 1.0), still_shot(640.0, 400.0, 1.0)]
    when:
        zap_ship(mutable game)
    then:
        lost = (not game.flying)
        one_left = (game.zaps.count() == 1)
