from shatterbelt.game.space import geometry.length, geometry.vector
from shatterbelt.game.state import world.dice, world.drone, world.game, world.material, world.rock, world.rock_size
from shatterbelt.game.state import world.shot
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
A shot that does not move.

x: Where it is across, as float64.
y: Where it is down, as float64.
left: How long it has left, in seconds, as float64.

made: The shot, as shot.
------------------------------------------------------------------------------------------------------------------------
function still_shot(x, y, left) returns made:
    return made = shot(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), left: left)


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
