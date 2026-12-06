class_name SharedRunRewards
extends RefCounted
## A private-room adapter for the owned starter authority or the retained guest.
## Nothing here advances the run. Choices resolve with the host's closed tick.

var _binding: PrivateRunBinding
var _encounter: StarterEncounter


static func host(binding: PrivateRunBinding, encounter: StarterEncounter) -> SharedRunRewards:
	if binding == null or not binding.owns_reward_authority(encounter) or encounter.shared_reward_epoch() == 0:
		return null
	var adapter := SharedRunRewards.new()
	adapter._binding = binding
	adapter._encounter = encounter
	return adapter


static func guest(binding: PrivateRunBinding) -> SharedRunRewards:
	if binding == null or binding.guest_grants() == null:
		return null
	var adapter := SharedRunRewards.new()
	adapter._binding = binding
	return adapter


func host_ordinals() -> Array[int]:
	return _encounter.reward_ordinals(SharedStarterOpening.HOST) if _host_epoch() > 0 else []


func host_offer(ordinal: int) -> RunRewardQueue.Offer:
	return _encounter.reward_offer(SharedStarterOpening.HOST, ordinal) if _host_epoch() > 0 else null


func request_host_choice(sequence: int, ordinal: int, option: StringName) -> RunAuthority.Admission:
	var epoch := _host_epoch()
	if epoch == 0:
		return RunAuthority.Admission.INACTIVE
	return _encounter.stage_shared_reward(SharedStarterOpening.HOST, epoch, sequence, ordinal, option)


func guest_ordinals() -> Array[int]:
	return _encounter.reward_ordinals(SharedStarterOpening.GUEST) if _host_epoch() > 0 else []


func packet_for_guest(ordinal: int) -> PackedByteArray:
	var epoch := _host_epoch()
	if epoch == 0:
		return PackedByteArray()
	var offer := _encounter.reward_offer(SharedStarterOpening.GUEST, ordinal)
	return SharedRewardWire.offer(_binding.run_id, epoch, offer) if offer != null else PackedByteArray()


func admit_guest(command: NativeSessionHost.Command) -> RunAuthority.Admission:
	var epoch := _host_epoch()
	if epoch == 0 or not _binding.owns_reward_command(command):
		return RunAuthority.Admission.INACTIVE
	var packet := SharedRewardWire.read(command.frame, SharedRewardWire.Stage.CHOICE, _binding.run_id, epoch)
	if packet == null:
		return RunAuthority.Admission.UNSUPPORTED_ACTION
	var option: Variant = packet.read_choice()
	if option == null:
		return RunAuthority.Admission.UNSUPPORTED_ACTION
	return _encounter.stage_shared_reward(SharedStarterOpening.GUEST, epoch, command.frame.sequence, packet.ordinal, option)


func closed_guest_results() -> Array[PackedByteArray]:
	var packets: Array[PackedByteArray] = []
	if not _binding.owns_reward_authority(_encounter) or _encounter.has_unpublished_tick():
		return packets
	var observed := _encounter.closed_result()
	var input_frame := _encounter.closed_input_frame()
	if input_frame.is_empty():
		return packets
	for outcome: Dictionary in observed["outcomes"]:
		if outcome.get("seat") == SharedStarterOpening.GUEST and outcome.has("request_sequence"):
			packets.append(SharedRewardWire.result(_binding.run_id, input_frame["epoch"], outcome))
	return packets


func read_guest_offer(frame: NativeSessionFrame, epoch: int, catalog: DefinitionCatalog) -> RunRewardQueue.Offer:
	if not _binding.owns_reward_frame(frame):
		return null
	var packet := SharedRewardWire.read(frame, SharedRewardWire.Stage.OFFER, _binding.run_id, epoch)
	return packet.read_offer(catalog) if packet != null else null


func guest_choice(epoch: int, ordinal: int, option: StringName) -> PackedByteArray:
	if _encounter != null or _binding.guest_grants() == null:
		return PackedByteArray()
	return SharedRewardWire.choice(_binding.run_id, epoch, ordinal, option)


func read_guest_result(frame: NativeSessionFrame, epoch: int) -> Dictionary:
	if not _binding.owns_reward_frame(frame):
		return {}
	var packet := SharedRewardWire.read(frame, SharedRewardWire.Stage.RESULT, _binding.run_id, epoch)
	return packet.read_result() if packet != null else {}


func _host_epoch() -> int:
	return _encounter.shared_reward_epoch() if _binding.owns_reward_authority(_encounter) else 0
