extends GutTest


func test_private_invitation_keeps_the_exact_paired_context() -> void:
	var host := "certificate".sha256_buffer()
	var guest := "guest signing key".sha256_buffer()
	var run := "run key".sha256_buffer()
	var credential := Crypto.new().generate_random_bytes(NativeJoinChallenge.DIGEST_SIZE)
	var invite := NativeSessionInvitation.create("127.0.0.1", 43121, 1, 2, run, host, guest, credential)
	assert_not_null(invite)
	if invite == null:
		return
	var code := invite.to_text()
	assert_lt(code.length(), NativeSessionInvitation.MAX_TEXT_CHARS)
	var decoded := NativeSessionInvitation.read_text("\n" + code + "\r\n", host, guest)
	assert_not_null(decoded)
	if decoded == null:
		return
	assert_eq(decoded.address, "127.0.0.1")
	assert_eq(decoded.port, 43121)
	assert_eq(decoded.generation, 1)
	assert_eq(decoded.seat, 2)
	assert_eq(decoded.run, run)
	assert_true(decoded.credential_bytes() == credential)
	decoded.clear_credential()
	assert_true(decoded.credential_bytes().is_empty())
	assert_true(decoded.to_text().is_empty())
	assert_null(NativeSessionInvitation.read_text(code, "other host".sha256_buffer(), guest))
	assert_null(NativeSessionInvitation.read_text(code, host, "other guest".sha256_buffer()))
	credential.fill(0)


func test_invitation_refuses_unapproved_destinations_and_noncanonical_context() -> void:
	var host := "certificate".sha256_buffer()
	var guest := "guest signing key".sha256_buffer()
	var digest := "fixture context".sha256_buffer()
	var invite := NativeSessionInvitation.create("192.168.2.30", 43121, 1, 1, digest, host, guest, digest)
	assert_not_null(invite)
	if invite == null:
		return
	var code := invite.to_text()
	assert_null(NativeSessionInvitation.read_text(code.replace("192.168.2.30", "8.8.8.8"), host, guest))
	assert_null(NativeSessionInvitation.read_text(code.replace("192.168.2.30", "0.0.0.0"), host, guest))
	assert_null(NativeSessionInvitation.read_text(code.replace('"43121"', '"043121"'), host, guest))
	assert_null(NativeSessionInvitation.read_text(code.replace('"43121"', '"65536"'), host, guest))
	assert_null(NativeSessionInvitation.read_text(code.replace('"43121"', '43121'), host, guest))
	assert_null(NativeSessionInvitation.read_text(code.replace(digest.hex_encode(), "z".repeat(64)), host, guest))
	assert_null(NativeSessionInvitation.read_text(" ".repeat(NativeSessionInvitation.MAX_TEXT_CHARS) + code, host, guest))
	assert_null(NativeSessionInvitation.create("127.0.0.1", 43121, 0, 1, digest, host, guest, digest))
	assert_null(NativeSessionInvitation.create("127.0.0.1", 43121, 1, 4, digest, host, guest, digest))
