from shatterbelt.game.piloting import steering.controls
from shatterbelt.game.space import geometry.vector
from shatterbelt.game.state import world.game, world.material, world.rock, world.rock_size, world.shot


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
Nothing held down.

held: The controls, as controls.
------------------------------------------------------------------------------------------------------------------------
function nothing_held() returns held:
    return held = controls(left: false, right: false, thrust: false, fire: false, blink: false)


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
