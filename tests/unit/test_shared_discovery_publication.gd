extends GutTest

const Trial := preload("res://dev/fixtures/wp23_shared_discovery_trial.gd")
const Commit := ProfileStore.CommitResult
const SHELTER := &"discovery-publication"


class Interrupted extends ProfileStore:
	var refuse := false
	var hide_discovery := false

	func _commit_io() -> bool:
		if refuse:
			return false
		var committed := super._commit_io()
		return committed and not hide_discovery

	func lookup(operation: String) -> ProfileStore.Receipt:
		if hide_discovery and operation.begins_with("discovery-group/"):
			var waiting := ProfileStore.Receipt.new()
			waiting.status = Commit.UNKNOWN
			waiting.id = operation
			return waiting
		return super.lookup(operation)


func test_native_piercing_fact_stays_private_across_refused_and_unobserved_writes() -> void:
	if not OS.has_feature("windows"):
		return
	for seat: StringName in [Trial.HOST, Trial.GUEST]:
		var scratch := DirAccess.create_temp("agip-shared-discovery-authority")
		var store := Interrupted.new()
		var recipient := ProfileStore.new()
		var issuer := Crypto.new().generate_rsa(2048)
		var guest_key := Crypto.new().generate_rsa(2048)
		var home := _binding("alice", issuer, issuer)
		var peer := _binding("bob", issuer, guest_key)
		assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		assert_eq(recipient.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		assert_eq(ProfileGrantSettlement.retain_original_binding(store, home, issuer).status, Commit.COMMITTED)
		assert_eq(ProfileGrantSettlement.retain_original_binding(store, peer, issuer).status, Commit.COMMITTED)
		assert_eq(ProfileGrantSettlement.retain_original_binding(recipient, peer, guest_key).status, Commit.COMMITTED)
		var encounter := Trial.create(store, issuer, home, peer, seat)
		assert_not_null(encounter)
		if encounter == null:
			store.close()
			recipient.close()
			continue
		var opening := store.verified_frontier(home.run)
		var before := store.checkpoint()
		store.refuse = true
		while encounter.next_tick() < 40 and encounter.close_tick():
			pass
		var held := encounter.next_tick()
		assert_lt(held, 40)
		assert_eq(encounter.closed_result().get("tick"), held - 1)
		assert_true(encounter.has_unpublished_tick())
		assert_null(encounter.view_for(seat))
		assert_eq(store.checkpoint(), before)
		assert_eq(store.verified_frontier(home.run), opening)
		assert_true(store.pending_grants().is_empty())
		assert_eq(store.balance("discovery/W04").sign_value, 0)
		store.refuse = false
		store.hide_discovery = true
		assert_false(encounter.close_tick())
		assert_eq(encounter.next_tick(), held)
		assert_null(encounter.view_for(seat))
		store.hide_discovery = false
		assert_true(encounter.close_tick())
		assert_eq(encounter.next_tick(), held + 1)
		var saved := store.verified_frontier(home.run)
		assert_eq(saved.get("tick"), held)
		assert_eq(store.checkpoint().generation, before.generation + 1)
		var image: Array = bytes_to_var(saved.image)
		assert_eq(image[1], ProfileMutation.sha256(opening.image))
		assert_eq(image[2].get("tick"), held)
		assert_eq(image[5].size(), 1)
		assert_eq(image[5][0].get("owner"), seat)
		assert_eq(image[5][0].get("source"), SpectralLance.FAMILY)
		assert_eq(image[5][0].get("discovery"), Trial.SPEAR)
		assert_eq(store.balance("discovery/W04").native_at_scale(0), int(seat == Trial.HOST))
		assert_eq(store.pending_grants().size(), int(seat == Trial.GUEST))
		if seat == Trial.GUEST and not store.pending_grants().is_empty():
			var packet: PackedByteArray = store.pending_grants()[0].body
			var first := ProfileGrantSettlement.apply(recipient, peer, guest_key, packet)
			assert_eq(first.receipt.status, Commit.COMMITTED)
			assert_true(recipient.close())
			assert_eq(recipient.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
			var replay := ProfileGrantSettlement.apply(recipient, peer, guest_key, packet)
			assert_eq(replay.receipt.status, Commit.DUPLICATE)
			assert_eq(replay.acknowledgement, first.acknowledgement)
			assert_eq(ProfileGrantSettlement.acknowledge(store, peer, replay.acknowledgement).status, Commit.COMMITTED)
		assert_eq(recipient.balance("discovery/W04").native_at_scale(0), int(seat == Trial.GUEST))
		assert_true(encounter.settle_orderly_quit())
		assert_true(store.close())
		assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		assert_eq(store.verified_frontier(home.run), saved)
		assert_true(store.pending_grants().is_empty())
		assert_true(store.close())
		assert_true(recipient.close())


func test_gameplay_fact_without_the_settlement_boundary_leaves_both_profiles_locked() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-shared-discovery-control")
	var store := ProfileStore.new()
	var guest := ProfileStore.new()
	var issuer := Crypto.new().generate_rsa(2048)
	var guest_key := Crypto.new().generate_rsa(2048)
	var home := _binding("alice", issuer, issuer)
	var peer := _binding("bob", issuer, guest_key)
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, home, issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, peer, issuer).status, Commit.COMMITTED)
	var encounter := Trial.create(store, issuer, home, peer, Trial.GUEST, false)
	assert_not_null(encounter)
	if encounter == null:
		store.close()
		guest.close()
		return
	var eligible := false
	while not eligible and encounter.next_tick() < 40 and encounter.close_tick():
		for outcome: Dictionary in encounter.closed_result()["outcomes"]:
			var fact: Dictionary = outcome.get("discovery", {})
			eligible = eligible or (fact.get("owner") == Trial.GUEST and fact.get("discovery") == Trial.SPEAR)
	assert_true(eligible)
	assert_eq(store.verified_frontier(home.run).get("tick"), 0)
	assert_true(store.pending_grants().is_empty())
	assert_eq(store.balance("discovery/W04").sign_value, 0)
	assert_eq(guest.balance("discovery/W04").sign_value, 0)
	assert_true(encounter.settle_orderly_quit())
	assert_true(store.close())
	assert_true(guest.close())


static func _binding(name: String, issuer: CryptoKey, key: CryptoKey) -> ProfileGrant.Binding:
	var binding := ProfileGrant.Binding.new()
	binding.run = String(SHELTER)
	binding.rules = String(SoloStarterRun.RULES)
	binding.catalog = String(Trial.ROSTER.revision)
	binding.recipient = name
	binding.issuer = issuer
	binding.recipient_key = key
	return binding
