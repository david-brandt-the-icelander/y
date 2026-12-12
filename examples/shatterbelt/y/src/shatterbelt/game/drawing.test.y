from standard.window import key
from shatterbelt.game.ranking import ranking.kept_score
from shatterbelt.game.scoring import losing.new_ship
from shatterbelt.game.space import geometry.vector
from shatterbelt.game.state import world.drone, world.game, world.material, world.pod, world.pod_kind, world.rock
from shatterbelt.game.state import world.rock_size, world.shot, world.summary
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
A kept score from wave 1.

place: Its place, as uint32.
score: The score, as uint32.

made: The kept score, as kept_score.
------------------------------------------------------------------------------------------------------------------------
function kept(place, score) returns made:
    return made = kept_score(place: place, score: score, wave: 1)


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


------------------------------------------------------------------------------------------------------------------------
A drone that does not move, ready to fire in 30 steps.

x: Where it is across, as float64.
y: Where it is down, as float64.
hunter: Whether it is a hunter, as boolean.

made: The drone, as drone.
------------------------------------------------------------------------------------------------------------------------
function still_drone(x, y, hunter) returns made:
    return made = drone(at: vector(x: x, y: y), velocity: vector(x: 0.0, y: 0.0), hunter: hunter, fire_steps: 30)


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
