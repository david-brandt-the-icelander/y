//! Lowered from `y/src/shatterbelt/game/space.test.y`. Each test says, in a comment, the path its Y source declares it covers.
//! An `or fail` in a test's `given` or `when` lowers to `expect`: a failure there fails the test.

use super::*;

#[test]
fn a_point_wraps() {
    // y: covers wrapped
    let kneg10_0_f64: f64 = -10.0;
    let k810_0_f64: f64 = 810.0;
    let inside = wrapped(&Vector { x: kneg10_0_f64, y: k810_0_f64 });
    let k1270_0_f64: f64 = 1270.0;
    let k10_0_f64: f64 = 10.0;
    assert!(inside == Vector { x: k1270_0_f64, y: k10_0_f64 }, "both_ways");
}

#[test]
fn before_the_start_wraps() {
    // y: covers wrapped_across > beyond.before
    let kneg1_0_f64: f64 = -1.0;
    let k1280_0_f64: f64 = 1280.0;
    let inside = wrapped_across(kneg1_0_f64, k1280_0_f64);
    let k1279_0_f64: f64 = 1279.0;
    assert!(inside == k1279_0_f64, "at_the_end");
}

#[test]
fn past_the_end_wraps() {
    // y: covers wrapped_across > beyond.after
    let k1280_0_f64: f64 = 1280.0;
    let k1280_0_f64_2: f64 = 1280.0;
    let inside = wrapped_across(k1280_0_f64, k1280_0_f64_2);
    let k0_0_f64: f64 = 0.0;
    assert!(inside == k0_0_f64, "at_the_start");
}

#[test]
fn on_the_side_stays() {
    // y: covers wrapped_across > beyond.within
    let k10_0_f64: f64 = 10.0;
    let k1280_0_f64: f64 = 1280.0;
    let inside = wrapped_across(k10_0_f64, k1280_0_f64);
    let k10_0_f64_2: f64 = 10.0;
    assert!(inside == k10_0_f64_2, "stays");
}

#[test]
fn vectors_add() {
    // y: covers plus
    let k1_0_f64: f64 = 1.0;
    let k2_0_f64: f64 = 2.0;
    let k3_0_f64: f64 = 3.0;
    let k4_0_f64: f64 = 4.0;
    let sum = plus(&Vector { x: k1_0_f64, y: k2_0_f64 }, &Vector { x: k3_0_f64, y: k4_0_f64 });
    let k4_0_f64_2: f64 = 4.0;
    let k6_0_f64: f64 = 6.0;
    assert!(sum == Vector { x: k4_0_f64_2, y: k6_0_f64 }, "added");
}

#[test]
fn a_vector_scales() {
    // y: covers scaled
    let k1_0_f64: f64 = 1.0;
    let kneg2_0_f64: f64 = -2.0;
    let k3_0_f64: f64 = 3.0;
    let product = scaled(&Vector { x: k1_0_f64, y: kneg2_0_f64 }, k3_0_f64);
    let k3_0_f64_2: f64 = 3.0;
    let kneg6_0_f64: f64 = -6.0;
    assert!(product == Vector { x: k3_0_f64_2, y: kneg6_0_f64 }, "three_times");
}

#[test]
fn a_vector_has_a_length() {
    // y: covers length
    let k3_0_f64: f64 = 3.0;
    let k4_0_f64: f64 = 4.0;
    let size = length(&Vector { x: k3_0_f64, y: k4_0_f64 });
    let k5_0_f64: f64 = 5.0;
    assert!(size == k5_0_f64, "five");
}

#[test]
fn a_unit_vector() {
    // y: covers unit
    let k0_0_f64: f64 = 0.0;
    let k5_0_f64: f64 = 5.0;
    let one = unit(&Vector { x: k0_0_f64, y: k5_0_f64 });
    let k0_0_f64_2: f64 = 0.0;
    let k1_0_f64: f64 = 1.0;
    assert!(one == Vector { x: k0_0_f64_2, y: k1_0_f64 }, "down");
}

#[test]
fn the_distance_is_straight() {
    // y: covers distance
    let k1_0_f64: f64 = 1.0;
    let k1_0_f64_2: f64 = 1.0;
    let k4_0_f64: f64 = 4.0;
    let k5_0_f64: f64 = 5.0;
    let apart = distance(&Vector { x: k1_0_f64, y: k1_0_f64_2 }, &Vector { x: k4_0_f64, y: k5_0_f64 });
    let k5_0_f64_2: f64 = 5.0;
    assert!(apart == k5_0_f64_2, "five");
}
