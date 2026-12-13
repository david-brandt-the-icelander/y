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
