from shatterbelt.game.space import geometry.length, geometry.vector
from shatterbelt.game.state import world.dice, world.game, world.gun, world.material, world.pod, world.pod_kind
from shatterbelt.game.state import world.rock, world.rock_size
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
