class_name ProfileUpgradePanel
extends PanelContainer
## Read confirmed career-stat ranks and submit purchases for the selected branch.

signal back_requested

const LABELS: Dictionary[StringName, String] = {
	&"maximum_hp": "Maximum HP",
	&"base_damage": "Base damage",
	&"physical_defense": "Physical defense",
	&"magical_defense": "Magical defense",
	&"movement": "Movement speed",
	&"automatic_attack_frequency": "Automatic attack frequency",
	&"manual_cooldown_recovery": "Manual cooldown recovery",
}

@onready var _common: Label = %Common
@onready var _rare: Label = %Rare
@onready var _branches: ItemList = %Branches
@onready var _title: Label = %UpgradeTitle
@onready var _rank: Label = %UpgradeRank
@onready var _price: Label = %UpgradePrice
@onready var _buy: Button = %BuyUpgrade
@onready var _status: Label = %PurchaseStatus
@onready var _back: Button = %BackFromUpgrades
var _store: ProfileStore
var _shop: ProfileShop
var _offer: ProfileShop.Offer
var _pending_offer: ProfileShop.Offer
var _request: String


func _ready() -> void:
	for stat: StringName in ProfileShop.UPGRADE_STATS:
		var index := _branches.add_item(LABELS[stat])
		_branches.set_item_metadata(index, stat)
	_branches.item_selected.connect(_select_branch)
	_buy.pressed.connect(_purchase)
	_back.pressed.connect(_back_to_preparation)


func show_profile(store: ProfileStore, shop: ProfileShop) -> void:
	_store = store
	_shop = shop
	_select_branch(0)
	show()
	_branches.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_back_to_preparation()


func _back_to_preparation() -> void:
	if _request.is_empty():
		back_requested.emit()


func _select_branch(index: int) -> void:
	if not _request.is_empty():
		return
	_branches.select(index)
	_refresh("")


func _refresh(message: String) -> void:
	var common := _store.balance(ProfileShop.COMMON)
	var rare := _store.balance(ProfileShop.RARE)
	_common.text = "Common  " + _amount(common)
	_rare.text = "Rare  " + _amount(rare)
	var index := _branches.get_selected_items()[0]
	var id: StringName = _branches.get_item_metadata(index)
	var rank := _shop.upgrade_rank(id)
	_title.text = LABELS[id]
	_rank.text = "Rank %d  ·  +%s%%" % [rank, _percentage(_shop.upgrade_basis_points(id))] if rank >= 0 else ""
	_offer = _shop.quote(id, rank + 1) if rank >= 0 else null
	_buy.text = "Buy next rank"
	_buy.disabled = true
	_price.text = ""
	_status.text = message
	if rank < 0 or common == null or rare == null:
		_status.text = "The profile is unavailable."
	elif _offer == null:
		_price.text = "Maximum rank"
	else:
		var currency := "common" if _offer.account == ProfileShop.COMMON else "rare"
		_price.text = "Rank %d  ·  +%s%% more\n%s %s currency" % [
			_offer.rank, _percentage(_offer.basis_points), _amount(_offer.price), currency]
		var balance := common if _offer.account == ProfileShop.COMMON else rare
		_buy.disabled = balance.compare(_offer.price) < 0
		if _buy.disabled and message.is_empty():
			_status.text = "Insufficient %s currency." % currency


func _purchase() -> void:
	if _request.is_empty():
		if _offer == null or _buy.disabled:
			return
		var nonce := Crypto.new().generate_random_bytes(16)
		if nonce.size() != 16:
			_status.text = "Could not start the purchase."
			return
		_request = "native-upgrade/" + nonce.hex_encode()
		_pending_offer = _offer
	var receipt := _shop.buy(_request, _pending_offer.id, _pending_offer.rank)
	if receipt.status in [ProfileStore.CommitResult.UNKNOWN, ProfileStore.CommitResult.UNAVAILABLE]:
		_back.disabled = true
		_branches.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_branches.focus_mode = Control.FOCUS_NONE
		_buy.text = "Retry purchase"
		_status.text = "Purchase status unavailable. Retry to confirm."
		return
	_request = ""
	_pending_offer = null
	_back.disabled = false
	_branches.mouse_filter = Control.MOUSE_FILTER_STOP
	_branches.focus_mode = Control.FOCUS_ALL
	if receipt.status in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]:
		_refresh("Upgrade saved.")
	else:
		_refresh("The upgrade could not be purchased.")


static func _amount(value: Quantity) -> String:
	return value.magnitude_text() if value != null else "Unavailable"


static func _percentage(basis_points: int) -> String:
	return String.num(float(basis_points) / 100.0, 2)
