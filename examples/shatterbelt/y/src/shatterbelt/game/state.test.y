from shatterbelt.game.space import geometry.length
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
