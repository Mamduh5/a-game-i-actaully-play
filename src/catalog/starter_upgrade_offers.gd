class_name StarterUpgradeOffers
extends Resource
## Authored finite career-stat offers for the native prototype.

@export var basis_points_per_rank: int
@export var common_prices: PackedInt32Array
@export var rare_last_rank: Array[StringName] = []
@export var rare_price: int


func build() -> Array[ProfileShop.Offer]:
	var offers: Array[ProfileShop.Offer] = []
	for stat: StringName in ProfileShop.UPGRADE_STATS:
		for index: int in common_prices.size():
			var last_rare := index == common_prices.size() - 1 and stat in rare_last_rank
			var offer := ProfileShop.Offer.new()
			offer.id = stat
			offer.rank = index + 1
			offer.account = ProfileShop.RARE if last_rare else ProfileShop.COMMON
			offer.price = Quantity.from_count(rare_price if last_rare else common_prices[index])
			offer.basis_points = basis_points_per_rank
			offers.append(offer)
	return offers
