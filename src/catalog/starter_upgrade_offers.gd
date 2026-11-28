class_name StarterUpgradeOffers
extends Resource
## Authored permanent purchases for the native prototype.

@export var basis_points_per_rank: int
@export var common_prices: PackedInt32Array
@export var rare_last_rank: Array[StringName] = []
@export var rare_price: int
@export var equipment_prices: Dictionary[int, int] = {}


func build(catalog: DefinitionCatalog = null) -> Array[ProfileShop.Offer]:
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
	if catalog != null:
		for kind: CatalogEntry.Kind in ProfileProgression.PREPARATION_KINDS:
			if not equipment_prices.has(kind):
				continue
			for id: StringName in catalog.ids_of_kind(kind):
				if catalog.lookup(id).eligibility != CatalogEntry.Eligibility.OWNERSHIP:
					continue
				var offer := ProfileShop.Offer.new()
				offer.id = id
				offer.account = ProfileShop.COMMON
				offer.price = Quantity.from_count(equipment_prices[kind])
				offers.append(offer)
	return offers
