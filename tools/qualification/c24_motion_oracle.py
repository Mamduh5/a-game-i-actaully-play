"""Exact collinear circle contacts for testing one logical tick of C24 motion."""

from dataclasses import dataclass, replace
from fractions import Fraction
import json


@dataclass(frozen=True)
class Circle:
    x: Fraction
    velocity: Fraction
    radius: Fraction = Fraction(2)

    def at(self, elapsed):
        return replace(self, x=self.x + elapsed * self.velocity)


def first_contact(first, second, portion=Fraction(1)):
    left, right = sorted((first, second), key=lambda circle: circle.x)
    gap = right.x - left.x - left.radius - right.radius
    if gap <= 0:
        raise ValueError("the reference requires initially separated circles")
    closing = left.velocity - right.velocity
    if closing <= 0:
        return None
    arrival = gap / closing
    return arrival if arrival <= portion else None


def describe(first, second, start=Fraction(0)):
    portion = Fraction(1) - start
    elapsed = first_contact(first, second, portion)
    if first_contact(second, first, portion) != elapsed:
        raise AssertionError("input order changed the contact")
    absolute = start + elapsed if elapsed is not None else None
    return {
        "start": start,
        "circles": [[circle.x, circle.velocity, circle.radius] for circle in (first, second)],
        "interval_fraction": elapsed / portion if elapsed is not None else None,
        "tick_fraction": absolute,
        "contact_centers": [circle.at(elapsed).x for circle in (first, second)] if elapsed is not None else [],
    }


def vectors():
    approach = describe(Circle(Fraction(0), Fraction(10)), Circle(Fraction(10), Fraction(-2)))
    frozen = describe(Circle(Fraction(0), Fraction(10)), Circle(Fraction(10), Fraction(0)))
    first = Circle(Fraction(0), Fraction(8))
    second = Circle(Fraction(10), Fraction(-2))
    before = describe(first, second)
    cut = Fraction(1, 4)
    moved_left, moved_right = first.at(cut), second.at(cut)
    delayed = describe(moved_left, replace(moved_right, velocity=Fraction(2)), cut)
    separated = describe(moved_left, replace(moved_right, velocity=Fraction(12)), cut)
    endpoint = describe(Circle(Fraction(0), Fraction(3)), Circle(Fraction(9), Fraction(-2)))
    # These two lanes can be placed on separate ordinates. Their bodies do
    # not interact, so only the order of their contacts matters here.
    other_lane = describe(Circle(Fraction(0), Fraction(8)), Circle(Fraction(10), Fraction(0)))
    untouched = {"moving": before["tick_fraction"], "other": other_lane["tick_fraction"]}
    resampled = dict(untouched, moving=delayed["tick_fraction"])
    untouched_order = sorted(untouched, key=untouched.__getitem__)
    resampled_order = sorted(resampled, key=resampled.__getitem__)
    assert approach["tick_fraction"] == Fraction(1, 2) and approach["contact_centers"] == [5, 9]
    assert frozen["tick_fraction"] == Fraction(3, 5)
    assert before["tick_fraction"] == Fraction(3, 5) and other_lane["tick_fraction"] == Fraction(3, 4)
    assert delayed["tick_fraction"] == Fraction(5, 6) and delayed["interval_fraction"] == Fraction(7, 9)
    assert separated["tick_fraction"] is None
    assert endpoint["tick_fraction"] == 1 and endpoint["contact_centers"] == [3, 7]
    assert untouched_order == ["moving", "other"] and resampled_order == ["other", "moving"]
    return {
        "approaching": approach,
        "frozen_receiver_control": frozen,
        "before_impulse": before,
        "after_delaying_impulse": delayed,
        "after_separating_impulse": separated,
        "at_tick_endpoint": endpoint,
        "independent_lane": other_lane,
        "order_before_resampling": untouched_order,
        "order_after_resampling": resampled_order,
    }


if __name__ == "__main__":
    print(json.dumps(vectors(), default=str, indent=2, sort_keys=True))
