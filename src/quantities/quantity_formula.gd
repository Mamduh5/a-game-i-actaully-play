class_name QuantityFormula
extends RefCounted
## Exact intermediate formula values for WP04. The posting owner chooses when
## to quantize each state-mutating output.

class BonusCategory:
	var values: Array[Quantity] = []


static func amplified_damage(base: Quantity, categories: Array[BonusCategory]) -> Quantity:
	if base == null or categories.is_empty():
		return base
	var one := Quantity.from_count(1)
	var offense := base
	for category: BonusCategory in categories:
		var multiplier := one
		for bonus: Quantity in category.values:
			multiplier = multiplier.add(bonus)
			if multiplier == null:
				return null
		offense = offense.multiply(multiplier)
		if offense == null:
			return null
	return offense


static func damage_component(base_with_flat_terms: Quantity, categories: Array[BonusCategory],
		defense: Quantity, reduction: Quantity, penetration: Quantity, mitigation_constant: Quantity,
		vulnerability: Quantity, immune: bool) -> QuantityFraction:
	if immune:
		return QuantityFraction.from_amount(Quantity.from_count(0))
	if (base_with_flat_terms == null or defense == null or reduction == null or penetration == null
			or vulnerability == null or mitigation_constant == null or mitigation_constant.sign_value <= 0):
		return null
	var offense := base_with_flat_terms if categories.is_empty() else amplified_damage(base_with_flat_terms, categories)
	if offense == null:
		return null
	# For these whole native operands the two mitigation constants cancel
	# exactly. Their product fits the widened range even at int64 limits.
	if (defense.sign_value == 0 and reduction.sign_value == 0 and penetration.sign_value == 0
			and vulnerability.native_at_scale(0) == 1
			and offense.scale == 0 and not offense.uses_limbs
			and mitigation_constant.scale == 0 and not mitigation_constant.uses_limbs):
		return QuantityFraction.from_amount(offense)
	var one := Quantity.from_count(1)
	var reduction_factor := one.subtract(reduction)
	var penetration_factor := one.subtract(penetration)
	if reduction_factor == null or penetration_factor == null:
		return null
	var effective := defense.multiply(reduction_factor)
	if effective == null:
		return null
	effective = effective.multiply(penetration_factor)
	if effective == null:
		return null
	var denominator := (effective if effective.sign_value > 0 else Quantity.from_count(0)).add(mitigation_constant)
	var numerator := offense.multiply(mitigation_constant)
	if numerator == null:
		return null
	numerator = numerator.multiply(vulnerability)
	return QuantityFraction.create(numerator, denominator)


static func source_limited_recovery(eligible_hp_loss: Quantity, rate: QuantityFraction,
		source_limit: Quantity, amplification: QuantityFraction) -> QuantityFraction:
	var eligible := QuantityFraction.from_amount(eligible_hp_loss)
	if eligible == null or rate == null or source_limit == null or amplification == null:
		return null
	var converted := eligible.times(rate)
	if converted == null:
		return null
	var threshold := source_limit.multiply(converted.divisor)
	if threshold == null:
		return null
	var allowed := QuantityFraction.from_amount(source_limit) if threshold.compare(converted.numerator) < 0 else converted
	return allowed.times(amplification)


## Exact compounded change from the Collapse tiers alone.
static func collapse_tier_factor(tier: int, for_hp: bool) -> QuantityFraction:
	if tier < 1:
		return null
	var base := QuantityFraction.create(Quantity.from_count(7 if for_hp else 5),
		Quantity.from_count(5 if for_hp else 4))
	return base.raised(tier)


## Exact time-zero factors at a specific Collapse tier.
static func collapse_factor(tier: int, for_hp: bool) -> QuantityFraction:
	var factor := collapse_tier_factor(tier, for_hp)
	if factor == null:
		return null
	return factor.times(QuantityFraction.from_amount(Quantity.from_count(3 if for_hp else 2)))


## Time-zero world factors from whole or fractional seconds, or exact logical ticks.
static func world_time_factor(elapsed: Quantity, for_hp: bool, units_per_second: int = 1) -> QuantityFraction:
	if elapsed == null or elapsed.sign_value < 0 or units_per_second < 1:
		return null
	var frequency := Quantity.from_count(units_per_second)
	var boundary := Quantity.from_count(1500).multiply(frequency)
	if elapsed.compare(boundary) < 0:
		var relative := QuantityFraction.create(elapsed, boundary)
		if relative == null:
			return null
		var square := relative.raised(2)
		if square == null:
			return null
		if for_hp:
			square = square.times(QuantityFraction.from_amount(Quantity.from_count(2)))
		return QuantityFraction.from_amount(Quantity.from_count(1)).plus(square) if square != null else null
	var since := elapsed.subtract(boundary)
	var tier_ratio := QuantityFraction.create(since, Quantity.from_count(120).multiply(frequency))
	if tier_ratio == null:
		return null
	var quotient := Quantity.divide_integers(tier_ratio.numerator, tier_ratio.divisor)
	if quotient.is_empty() or quotient[0] == null or quotient[0].uses_limbs:
		return null
	var elapsed_tiers: int = quotient[0].native_at_scale(0)
	return collapse_factor(elapsed_tiers + 1, for_hp) if elapsed_tiers < Quantity.INT_MAX else null
