from shatterbelt.game.space import geometry.vector
from shatterbelt.game.state import world.game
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
