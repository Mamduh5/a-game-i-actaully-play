extends Control
## The active authority owns gameplay and durable quit settlement.

## User argument that prints identity and quits with exit code 0 (headless smoke checks).
const EXIT_AFTER_BOOT_ARG := "--agip-exit-after-boot"
const ORDINARY_EXPOSURE_TEXT := "Some ordinary earnings from the previous run may be missing.\nThe amount could not be determined."
const DUPLICATE_RUNES_TEXT := "Choose different runes or leave a slot empty."
const SOLO_CONTROLS := "W A S D or right-click to move  ·  Left-click to use your ability"
const LOCAL_CERTIFICATE_SECONDS := 365 * 24 * 60 * 60
const ROSTER: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
const UPGRADES: StarterUpgradeOffers = preload("res://src/catalog/starter_upgrade_offers.tres")

@onready var _identity_label: Label = %IdentityLabel
@onready var _layout: VBoxContainer = $Layout
@onready var _entry: VBoxContainer = %ProfileEntry
@onready var _profile_choice: HBoxContainer = %ProfileChoice
@onready var _profile_name: LineEdit = %ProfileName
@onready var _open_profile_button: Button = %OpenProfile
@onready var _preparation: HBoxContainer = %RunChoice
@onready var _hero_choice: OptionButton = %HeroChoice
@onready var _weapon_choice: OptionButton = %WeaponChoice
@onready var _rune_row: HBoxContainer = %RuneChoice
@onready var _rune_slots: Array[OptionButton] = [%FirstRune, %SecondRune]
@onready var _start_button: Button = %StartSolo
@onready var _prepare_identity_button: Button = %PrepareIdentity
@onready var _peer_setup_button: Button = %OpenPeerSetup
@onready var _private_room_button: Button = %OpenPrivateRoom
@onready var _private_room: PrivateRoomPanel = $PrivateRoom
@onready var _peer_setup: PanelContainer = $PeerSetup
@onready var _own_pairing_fingerprint: LineEdit = %OwnPairingFingerprint
@onready var _peer_card: LineEdit = %PeerCard
@onready var _peer_fingerprint: LineEdit = %PeerFingerprint
@onready var _pairing_status: Label = %PairingStatus
@onready var _status: Label = %ProfileStatus
@onready var _candidate_button: Button = %ChooseCandidates
@onready var _candidate_editor: RunProgressionPanel = $CandidateEditor
@onready var _codex_button: Button = %OpenCodex
@onready var _codex: ProfileCodexPanel = $ProfileCodex
@onready var _upgrades_button: Button = %OpenUpgrades
@onready var _equipment_button: Button = %OpenEquipment
@onready var _upgrade_panel: ProfileUpgradePanel = $PermanentUpgrades
var _profile: ProfileStore
var _authority: RunAuthority
var _progression: ProfileProgression
var _shop: ProfileShop
var _shop_button: Button
var _catalog: DefinitionCatalog
var _candidate_pool: Array[StringName] = []
var _solo: SoloStarterRun
var _starting: SoloStarterRun
var _owns_profile: bool
var _identity_protection: ProfileWindowsProtection
var _local_identity: ProfileLocalIdentity
var _unfinished_host_run := ""
var _selected_peer_fingerprint := ""
var _identity_pending := false
var _return_pending: bool
var _quit_requested := false
var _retry_at: int


func _ready() -> void:
	get_tree().auto_accept_quit = false
	set_process(false)
	var info := BuildInfo.collect()
	print(BuildInfo.format_boot_line(info))
	_identity_label.text = BuildInfo.format_display(info)
	if BuildInfo.has_user_flag(OS.get_cmdline_user_args(), EXIT_AFTER_BOOT_ARG):
		get_tree().quit.call_deferred(0)
		return
	if get_parent() == get_tree().root:
		_identity_label.hide()
		_entry.show()
		_profile_name.max_length = ProfileStore.MAX_PROFILE_ID_LENGTH
		_open_profile_button.pressed.connect(_open_local_profile)
		_profile_name.text_submitted.connect(func(_value: String) -> void: _open_local_profile())
		_start_button.pressed.connect(_start_solo)
		_prepare_identity_button.pressed.connect(_prepare_local_identity)
		_peer_setup_button.pressed.connect(_show_peer_setup)
		_private_room_button.pressed.connect(_show_private_room)
		_private_room.returned.connect(_return_from_private_room)
		%CopyPairingCard.pressed.connect(_copy_pairing_text.bind(false))
		%CopyPairingFingerprint.pressed.connect(_copy_pairing_text.bind(true))
		%ConfirmPairing.pressed.connect(_confirm_pairing)
		%ClosePeerSetup.pressed.connect(_hide_peer_setup)
		_peer_card.max_length = ProfilePeerPairing.MAX_CARD_CHARS
		_peer_fingerprint.max_length = 64
		_candidate_pool.resize(RunPreparation.CANDIDATE_SLOTS)
		_candidate_pool.fill(&"")
		_candidate_button.pressed.connect(_show_candidate_pool)
		_candidate_editor.candidates_saved.connect(_save_candidate_pool)
		_candidate_editor.dismissed.connect(_hide_candidate_pool)
		_codex_button.pressed.connect(_show_codex)
		_codex.back_requested.connect(_hide_codex)
		_upgrades_button.pressed.connect(_show_upgrades)
		_equipment_button.pressed.connect(_show_upgrades.bind(true))
		_upgrade_panel.back_requested.connect(_hide_upgrades)
		for slot: OptionButton in _rune_slots:
			slot.item_selected.connect(_refresh_rune_limits)


func _open_local_profile() -> void:
	if _profile != null or _quit_requested:
		return
	var id := _profile_name.text.strip_edges()
	if not ProfileStore.valid_identity(id):
		_status.text = "Use lowercase letters, numbers, hyphens or underscores for the profile ID."
		return
	var profile := ProfileStore.new()
	match profile.open(id):
		ProfileStore.OpenResult.OPENED: pass
		ProfileStore.OpenResult.BUSY:
			_status.text = "This profile is already open. Close the other session and try again."
			return
		ProfileStore.OpenResult.UNSUPPORTED:
			_status.text = "Local profiles require the native Windows build."
			return
		_:
			_status.text = "This profile could not be opened."
			return
	var catalog := ROSTER.compile()
	var progression := ProfileProgression.open(profile, catalog)
	var shop := ProfileShop.open(profile, catalog, String(SoloStarterRun.RULES), UPGRADES.build(catalog))
	if progression == null or shop == null or not bind_profile(profile):
		profile.close()
		_status.text = "Profile data could not be read."
		return
	_owns_profile = true
	_unfinished_host_run = SharedRunInterruption.unfinished_original_run(profile)
	_progression = progression
	_shop = shop
	_catalog = catalog
	_profile_choice.hide()
	_refresh_equipment_choices()
	_rune_row.show()
	_preparation.show()
	_candidate_button.show()
	_codex_button.show()
	_upgrades_button.show()
	_equipment_button.show()
	_refresh_identity_action()
	_prepare_identity_button.show()
	_refresh_preparation_status()
	_start_button.grab_focus()


func _refresh_identity_action() -> void:
	var selection := _profile.lookup(ProfileIdentityFile.SELECTION_OPERATION)
	_prepare_identity_button.text = ("Set up local identity" if selection.status == ProfileStore.CommitResult.MISSING
		else "Open local identity")


func _prepare_local_identity() -> void:
	if (not _owns_profile or _identity_pending or _local_identity != null or _quit_requested
			or _starting != null or _solo != null or not _layout.visible):
		return
	if not ProfileWindowsProtection.available():
		_status.text = "Windows local protection is unavailable. You can still start a solo run."
		return
	_identity_protection = ProfileWindowsProtection.new(get_tree())
	var custody := ProfileIdentityCustody.bind(_profile, _identity_protection.protect, _identity_protection.unprotect)
	if custody == null:
		_status.text = "The local identity could not be opened."
		return
	_identity_pending = true
	_lock_preparation(true)
	_start_button.disabled = true
	_status.text = "Preparing local identity…"
	var selection := _profile.lookup(ProfileIdentityFile.SELECTION_OPERATION)
	var now := int(Time.get_unix_time_from_system())
	var identity := await custody.open_identity(maxi(0, now - 60), now + LOCAL_CERTIFICATE_SECONDS,
		selection.status == ProfileStore.CommitResult.MISSING)
	_identity_pending = false
	if _quit_requested:
		return
	_lock_preparation(false)
	_start_button.disabled = false
	if identity == null:
		_refresh_identity_action()
		_status.text = "The local identity could not be opened. You can still start a solo run."
		return
	var previous := SharedRunInterruption.ColdOutcome.SKIPPED
	var recovering := false
	if not _unfinished_host_run.is_empty():
		_identity_pending = true
		_lock_preparation(true)
		recovering = await _private_room.recover_original_room(_profile, identity, _catalog, StringName(_unfinished_host_run))
		_identity_pending = false
		if _quit_requested:
			request_orderly_quit()
			return
		_lock_preparation(false)
		if not recovering:
			previous = SharedRunInterruption.confirm_unproved_restart(_profile, _unfinished_host_run, identity.signing_key())
			if previous == SharedRunInterruption.ColdOutcome.WAITING:
				_refresh_identity_action()
				_status.text = "The previous private run's interruption could not be saved. Open local identity to retry."
				return
		_unfinished_host_run = ""
	_local_identity = identity
	_prepare_identity_button.text = "Local identity ready"
	_peer_setup_button.show()
	_private_room_button.show()
	_refresh_preparation_status()
	if previous == SharedRunInterruption.ColdOutcome.INTERRUPTED:
		_status.text += "\nThe previous private run was interrupted. Settled progress was retained."
	if recovering:
		_layout.hide()
	else:
		_start_button.grab_focus()


func _show_peer_setup() -> void:
	if (_local_identity == null or _identity_pending or _quit_requested or _starting != null
			or _solo != null or not _layout.visible):
		return
	_own_pairing_fingerprint.text = ProfilePeerPairing.public_card(_local_identity).sha256_text()
	_pairing_status.text = ""
	_layout.hide()
	_peer_setup.show()
	_peer_card.grab_focus()


func _hide_peer_setup() -> void:
	_peer_setup.hide()
	_layout.show()
	_peer_setup_button.grab_focus()


func _copy_pairing_text(fingerprint_only: bool) -> void:
	if not _peer_setup.visible or _quit_requested:
		return
	if fingerprint_only:
		DisplayServer.clipboard_set(_own_pairing_fingerprint.text)
		_pairing_status.text = "Fingerprint copied."
	else:
		DisplayServer.clipboard_set(ProfilePeerPairing.public_card(_local_identity))
		_pairing_status.text = "Identity card copied."


func _confirm_pairing() -> void:
	if not _peer_setup.visible or _quit_requested:
		return
	var fingerprint := _peer_fingerprint.text.strip_edges().to_lower()
	var card := _peer_card.text.strip_edges()
	var peer: ProfilePeerPairing
	if card.is_empty():
		peer = ProfilePeerPairing.reopen(_profile, _local_identity, fingerprint)
	else:
		peer = ProfilePeerPairing.enroll(_profile, _local_identity, card, fingerprint)
	if peer == null:
		_pairing_status.text = "The peer identity could not be verified or saved. Check the card and fingerprint."
		return
	_peer_card.clear()
	_selected_peer_fingerprint = fingerprint
	_pairing_status.text = "Paired with %s." % peer.peer_profile


func _show_private_room() -> void:
	if (_local_identity == null or _identity_pending or _quit_requested or _starting != null
			or _solo != null or not _layout.visible):
		return
	var preparation := _selected_preparation()
	if preparation == null:
		_status.text = "Choose valid equipment before entering the private room."
		return
	if _private_room.open_room(_profile, _local_identity, _selected_peer_fingerprint,
			SoloStarterRun.RULES, _catalog.revision, preparation):
		_layout.hide()


func _return_from_private_room() -> void:
	if _quit_requested:
		request_orderly_quit()
		return
	_refresh_equipment_choices()
	_refresh_preparation_status()
	if _private_room.recovery_interrupted:
		_status.text += "\nThe previous private run was interrupted. Settled progress was retained."
	_layout.show()
	_private_room_button.grab_focus()


func _refresh_equipment_choices() -> void:
	var unlocked := _progression.preparation_unlocks()
	_fill_choice(_hero_choice, RunPreparation.available(_catalog, CatalogEntry.Kind.HERO, unlocked))
	_fill_choice(_weapon_choice, RunPreparation.available(_catalog, CatalogEntry.Kind.WEAPON, unlocked))
	var runes: Array[StringName] = [&""]
	runes.append_array(RunPreparation.available(_catalog, CatalogEntry.Kind.RUNE, unlocked))
	for slot: OptionButton in _rune_slots:
		_fill_choice(slot, runes)
	_refresh_rune_limits()


static func _fill_choice(choice: OptionButton, available: Array[StringName]) -> void:
	var previous: StringName = choice.get_selected_metadata() if choice.selected >= 0 else &""
	choice.clear()
	for id: StringName in available:
		choice.add_item("Empty" if id.is_empty() else ROSTER.display_names.get(id, String(id)))
		choice.set_item_metadata(choice.item_count - 1, id)
	if not available.is_empty():
		choice.select(maxi(0, available.find(previous)))


func _refresh_rune_limits(_selected: int = 0) -> void:
	var first: StringName = _rune_slots[0].get_selected_metadata()
	var second: StringName = _rune_slots[1].get_selected_metadata()
	for index: int in _rune_slots.size():
		var slot := _rune_slots[index]
		var other := second if index == 0 else first
		for option: int in slot.item_count:
			slot.set_item_disabled(option, not other.is_empty() and slot.get_item_metadata(option) == other)
	if _status.text == DUPLICATE_RUNES_TEXT and (first.is_empty() or first != second):
		_refresh_preparation_status()


func _start_solo() -> void:
	if (_quit_requested or _shop == null or _solo != null or _identity_pending
			or _codex.visible or _candidate_editor.visible or _upgrade_panel.visible
			or _peer_setup.visible or _private_room.visible):
		return
	if _starting == null:
		var first: StringName = _rune_slots[0].get_selected_metadata()
		if not first.is_empty() and first == _rune_slots[1].get_selected_metadata():
			_status.text = DUPLICATE_RUNES_TEXT
			return
		_starting = SoloStarterRun.assemble(_profile, _selected_preparation())
	if _starting == null:
		_status.text = "The run could not be prepared."
		return
	var opening := _starting.opening_frontier()
	if opening == null or not bind_run(_starting.authority, opening):
		_lock_preparation(true)
		_status.text = "The run could not be recorded. Select Start solo to retry."
		return
	_solo = _starting
	_starting = null
	_layout.hide()
	_solo.end_requested.connect(_return_to_preparation)
	add_child(_solo)


func _selected_preparation() -> RunPreparation:
	if _shop == null or _hero_choice.selected < 0 or _weapon_choice.selected < 0:
		return null
	var hero: StringName = _hero_choice.get_selected_metadata()
	var weapon: StringName = _weapon_choice.get_selected_metadata()
	var runes: Array[StringName] = [_rune_slots[0].get_selected_metadata(), _rune_slots[1].get_selected_metadata()]
	return _shop.prepare(hero, weapon, runes, _candidate_pool)


func _return_to_preparation() -> void:
	if _quit_requested or _solo == null:
		return
	_return_pending = true
	_solo.freeze_for_exit()
	if not _authority.settle_orderly_quit():
		_retry_at = Time.get_ticks_msec() + 1000
		set_process(true)
		return
	_solo.queue_free()
	_solo = null
	_authority = null
	_return_pending = false
	_lock_preparation(false)
	_refresh_preparation_status()
	_layout.show()
	_start_button.grab_focus()
	set_process(false)


func _lock_preparation(locked: bool) -> void:
	_hero_choice.disabled = locked
	_weapon_choice.disabled = locked
	_candidate_button.disabled = locked
	_codex_button.disabled = locked
	_upgrades_button.disabled = locked
	_equipment_button.disabled = locked
	_prepare_identity_button.disabled = locked or _local_identity != null
	_peer_setup_button.disabled = locked
	_private_room_button.disabled = locked
	for slot: OptionButton in _rune_slots:
		slot.disabled = locked


func _show_candidate_pool() -> void:
	if _solo != null or _starting != null or _progression == null or _quit_requested:
		return
	_layout.hide()
	_candidate_editor.edit_candidates(_catalog, _progression.preparation_unlocks(), ROSTER.display_names, _candidate_pool)


func _save_candidate_pool(candidates: Array[StringName]) -> void:
	_candidate_pool = candidates.duplicate()
	_hide_candidate_pool()


func _hide_candidate_pool() -> void:
	_candidate_editor.hide()
	_layout.show()
	_candidate_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _candidate_editor.visible:
		_hide_candidate_pool()
	elif _peer_setup.visible:
		_hide_peer_setup()
	elif _private_room.visible:
		_private_room.close_room()
	else:
		return
	get_viewport().set_input_as_handled()


func _show_codex() -> void:
	if _solo != null or _starting != null or _quit_requested:
		return
	if _codex.show_profile(_progression, _catalog, ROSTER.display_names, _profile):
		_layout.hide()


func _hide_codex() -> void:
	_codex.hide()
	_layout.show()
	_codex_button.grab_focus()


func _show_upgrades(equipment: bool = false) -> void:
	if _solo != null or _starting != null or _shop == null or _quit_requested:
		return
	_layout.hide()
	_shop_button = _equipment_button if equipment else _upgrades_button
	if equipment:
		_upgrade_panel.show_profile(_profile, _shop, ROSTER.display_names)
	else:
		_upgrade_panel.show_profile(_profile, _shop)


func _hide_upgrades() -> void:
	_upgrade_panel.hide()
	_refresh_equipment_choices()
	_refresh_preparation_status()
	_layout.show()
	_shop_button.grab_focus()


func _refresh_preparation_status() -> void:
	var saved := _profile.balance(StarterEncounter.COMMON_CURRENCY)
	var shown := saved.magnitude_text() if saved != null else "Unavailable"
	_status.text = "Profile %s  ·  Common currency %s\n%s" % [_profile.identity(), shown, SOLO_CONTROLS]


func bind_profile(profile: ProfileStore) -> bool:
	if not is_node_ready() or _profile != null or _authority != null or _quit_requested:
		return false
	var settlement := ProfileOrdinarySession.reopen_status(profile)
	if settlement == ProfileOrdinarySession.ReopenStatus.UNAVAILABLE:
		return false
	_profile = profile
	if settlement == ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE:
		_identity_label.text = ORDINARY_EXPOSURE_TEXT if _entry.visible else _identity_label.text + "\n\n" + ORDINARY_EXPOSURE_TEXT
		_identity_label.show()
	return true


func bind_run(authority: RunAuthority, opening: ProfileMutation.Frontier = null) -> bool:
	if (authority == null or authority.checkpoint().is_empty() or _authority != null or _quit_requested
			or (opening != null and _profile == null)):
		return false
	if _profile != null and not authority.begin_ordinary_session(_profile, opening):
		return false
	_authority = authority
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		request_orderly_quit()


func request_orderly_quit() -> void:
	_quit_requested = true
	if _identity_pending:
		_identity_protection.cancel()
	if _solo != null:
		_solo.freeze_for_exit()
	if _private_room.draining():
		_private_room.close_room()
		return
	var pending: RunAuthority = _authority if _starting == null else _starting.authority
	if pending == null or pending.settle_orderly_quit():
		set_process(false)
		get_tree().quit()
		return
	if _solo != null:
		_solo.hide()
		_layout.show()
		_entry.hide()
	_identity_label.text = "Saving run earnings. Retrying before exit.\nForcing the game closed can lose uncommitted earnings."
	_identity_label.show()
	_retry_at = Time.get_ticks_msec() + 1000
	set_process(true)


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= _retry_at:
		if _quit_requested:
			request_orderly_quit()
		elif _return_pending:
			_return_to_preparation()


func _exit_tree() -> void:
	if _identity_pending:
		_identity_protection.cancel()
	if _starting != null:
		_starting.free()
	if _owns_profile:
		_profile.close()
