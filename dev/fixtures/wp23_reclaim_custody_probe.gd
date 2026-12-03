extends Node
## Disposable profile witness for protected proposal retention across processes.

const PROFILE := "native-guest"
const ARMS := ["retain", "reopen", "rotate", "reopen-rotated"]


func _ready() -> void:
	_exercise.call_deferred()


func _exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ARMS or not DirAccess.dir_exists_absolute(args[1]):
		get_tree().quit(2)
		return
	var arm := args[0]
	var profile := ProfileStore.new()
	if profile.open(PROFILE, args[1]) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(2)
		return
	var provider := ProfileWindowsProtection.new(get_tree())
	var host := "WP23 witness original certificate".sha256_buffer()
	var run := "WP23 witness original run".sha256_buffer()
	var signer := "WP23 witness guest signing identity".sha256_text()
	var owner := ProfileGuestReclaim.bind(profile, signer, host, run, 1, provider.protect, provider.unprotect)
	var generation := 2 if arm in ["rotate", "reopen-rotated"] else 1
	var proposed := ("WP23 disposable test proposal %d" % generation).sha256_buffer()
	var passed := true
	if arm in ["retain", "rotate"]:
		passed = await owner.retain(generation, proposed)
	var token := await owner.reopen()
	var saved := profile.verified_frontier(owner._record)
	var mismatched := ProfileGuestReclaim.bind(profile, signer, host, "a different run".sha256_buffer(), 1,
		provider.protect, provider.unprotect)
	var rejected := (await mismatched.reopen()) == null
	var matches := token != null and token.generation == generation and token.bytes == proposed
	if token != null:
		token.bytes.fill(0)
	var wrapped: PackedByteArray = saved.get("image", PackedByteArray())
	var checkpoint := profile.checkpoint()
	passed = (passed and matches and rejected and not wrapped.is_empty() and wrapped != proposed
		and checkpoint.get("generation") == generation and profile.close())
	proposed.fill(0)
	print("WP23_RECLAIM_CUSTODY ", JSON.stringify({
		"passed": passed, "arm": arm, "generation": generation, "sequence": saved.get("tick", -1),
		"protected_digest": ProfileMutation.sha256(wrapped), "cross_run_refused": rejected,
	}))
	get_tree().quit(0 if passed else 1)
