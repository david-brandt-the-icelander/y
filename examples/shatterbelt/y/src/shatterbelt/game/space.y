module shatterbelt.game.space


-- The field, and the vectors everything in it moves by.
public facet geometry:
    -- The field the game is flown in, in pixels.
    constants field:
        width is float64 = 1280.0
        height is float64 = 800.0


    -- A point or a velocity in the field: in pixels, or in pixels a second, x to the right and y down.
    structure vector:
        x is float64
        y is float64


    ------------------------------------------------------------------------------------------------------------------------
    The sum of two vectors.

    a: One, as vector.
    b: The other, as vector.

    sum: Their sum, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function plus(a, b) returns sum:
        return sum = vector(x: a.x + b.x, y: a.y + b.y)


    ------------------------------------------------------------------------------------------------------------------------
    A vector multiplied by a number.

    v: The vector, as vector.
    by: The number, as float64.

    product: The vector, that many times as long, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function scaled(v, by) returns product:
        return product = vector(x: v.x * by, y: v.y * by)


    ------------------------------------------------------------------------------------------------------------------------
    How long a vector is.

    v: The vector, as vector.

    size: Its length, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function length(v) returns size:
        return size = (v.x * v.x + v.y * v.y).square_root()


    ------------------------------------------------------------------------------------------------------------------------
    A vector of length 1, the same way as one that is longer than nothing.

    v: The vector, as vector.

    one: The vector of length 1, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function unit(v) returns one:
        return one = scaled(v, 1.0 / length(v))


    ------------------------------------------------------------------------------------------------------------------------
    The distance between two points, straight across the field.

    a: One, as vector.
    b: The other, as vector.

    apart: The distance, in pixels, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function distance(a, b) returns apart:
        return apart = length(vector(x: a.x - b.x, y: a.y - b.y))


    ------------------------------------------------------------------------------------------------------------------------
    A point in the field: one past an edge comes back at the opposite one.

    point: The point, as vector.

    inside: The point in the field, as vector.
    ------------------------------------------------------------------------------------------------------------------------
    function wrapped(point) returns inside:
        return inside = vector(x: wrapped_across(point.x, field.width), y: wrapped_across(point.y, field.height))


    ------------------------------------------------------------------------------------------------------------------------
    A position along one side of the field, wrapped into it.

    value: The position, as float64.
    size: The side's length, as float64.

    inside: The position from 0 up to the side's length, as float64.
    ------------------------------------------------------------------------------------------------------------------------
    function wrapped_across(value, size) returns inside:
        conditional beyond = value:
            condition beyond.before = (beyond < 0.0):
                return inside = beyond + size
            condition beyond.after = (beyond >= size):
                return inside = beyond - size
            else beyond.within:
                return inside = beyond
