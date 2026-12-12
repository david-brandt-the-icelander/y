from standard.window import key
from shatterbelt.game.scoring import losing.new_ship
from shatterbelt.game.space import geometry.vector
from shatterbelt.game.state import world.game, world.gun, world.shot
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


-- With rapid fire, a ship holding Space fires every 0.075 s.
test rapid_fire_waits_less
        covers reload_time > holding > rapid:
    when:
        wait = reload_time(true, gun.rapid)
    then:
        rapid = (wait == 0.075)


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
