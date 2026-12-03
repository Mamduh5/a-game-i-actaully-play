extends GutTest


func test_timed_out_child_releases_provider_for_a_real_round_trip() -> void:
	if not ProfileWindowsProtection.available():
		pending("Requires the inbox Windows DPAPI provider.")
		return
	var provider := ProfileWindowsProtection.new(get_tree())
	var stuck := Marshalls.raw_to_base64("Start-Sleep -Seconds 20".to_utf16_buffer())
	var result := await provider._exchange(ProfileWindowsProtection._executable(), stuck,
		"test\n".to_ascii_buffer(), 100)
	assert_true(result.is_empty(), "A stuck child cannot supply key material.")
	assert_eq(provider._child_pid, 0)
	var context := "profile custody".sha256_buffer()
	var key := Crypto.new().generate_random_bytes(ProfileLocalIdentity.WRAPPING_KEY_BYTES)
	var wrapped := await provider.protect(key, context)
	assert_false(wrapped.is_empty())
	assert_false(wrapped == key)
	var revealed := await provider.unprotect(wrapped, context)
	assert_true(revealed == key)
	revealed.fill(0)
	key.fill(0)
	var refused := await provider.unprotect(wrapped, "another profile custody".sha256_buffer())
	assert_true(refused.is_empty())


func test_missing_or_oversized_child_reply_fails_closed() -> void:
	var provider := ProfileWindowsProtection.new(get_tree())
	var missing := await provider._exchange("", "", PackedByteArray(), 100)
	assert_true(missing.is_empty())
	if not ProfileWindowsProtection.available():
		return
	var noisy := Marshalls.raw_to_base64("[Console]::WriteLine('A' * 2048)".to_utf16_buffer())
	var long_reply := await provider._exchange(ProfileWindowsProtection._executable(), noisy,
		"test\n".to_ascii_buffer(), 1000)
	assert_true(long_reply.is_empty())
	assert_eq(provider._child_pid, 0)
