# WP23 Windows profile protection provider

**REVIEW REQUIRED.** Codex owns the production Windows protection adapter and its explicit connection to the opened profile on `work/r41-wp23-platform-custody`. Antigravity/Gemini independently reviews `48986a18aab00b95647091457d0ebc4a180535ee..a854ec83eb5ee128ee7bb042b274acc6d420cac9`, tree `8e512672e857bc05bca0e5097e334c0c518dc70c`.

Use the independently qualified Windows current-user DPAPI pipe and the landed custody owner. Exercise bounded child completion, refusal and unavailable-provider cases, explicit first setup in the normal application, and cold reopening of the exact selected identity. Verify ordinary solo behavior alongside the new entry. M4's peer connection, signed discovery issuance and full recovery retain their separate gates.

[Windows qualification](WP23-windows-custody.md#independent-antigravity-disposition) · [Application custody](WP23-application-custody.md#independent-antigravity-disposition) · [R40 integration](DEV-INTEGRATION-R40.md#r40-m4-landed)

## Normal profile preparation

After opening an exclusive local Windows profile, the player can choose **Set up local identity** once and **Open local identity** on later launches. Solo preparation continues to work when Windows protection is unavailable. The action binds the R40 custody owner to the inbox Windows PowerShell current-user DPAPI API. The executable resolves through the absolute Windows system root. A fixed script receives the key and 32-byte custody context over private standard I/O. Requests, replies and child time are bounded. Refusal, missing executable, unexpected response and a canceled child return no key. The loaded signing key and DTLS certificate are retained by the open application shell. Initial setup uses a one-year certificate and a 60-second clock allowance. Local identity renewal, portability, cooperative entry and signed grant integration remain open.

## Writer verification

- Pinned Godot `4.7.stable.official.5b4e0cb0f`, cold archive and exact discovery of **628/628 GUT tests**, 32,066 assertions. The provider test terminated an actual stuck child, reused the same adapter successfully, rejected a wrong context and rejected missing or oversized responses.
- Audited **327 Windows Player files**. The normal app and adapter were present. Dev, GUT, tests, tooling and MCP runtime were excluded. An isolated Player boot passed. The clean archive at `3da57dd3e9a620cd455a5a4a5095944c85044d9f` and final candidate have identical production, test, project and export files. The final commit types one Dev witness value explicitly and the corrected Windows Dev export used the final SHA.
- In the final Windows Dev build, both headless and rendered first setup committed selection at generation one. Separate cold processes reopened the same signer and certificate, signed and verified a test digest, and kept both ticket hash and checkpoint unchanged. A competing open was refused by the profile lease. The native verifier requires exactly one SQLite lock diagnostic with the competing-open fixture frame and rejects other script or engine errors. The unavailable provider case left selection and ticket absent, and entered a solo run through the same preparation screen.
- All ten established custody restart and fault cases passed against the final Dev build. The low-level DPAPI create, cold reopen, wrong-context/ciphertext, corrupt or missing file, and restored-original controls also passed with the production adapter. Test profiles stayed in managed scratch. The retained rendered PNG shows the identity ready state alongside the ordinary preparation controls.

Independent review should try to cross the exclusive profile boundary during a pending child, re-run the stuck-child and refusal controls, verify the fixed command and data path, and compare the actual cold signer, certificate, selected generation and ticket. Use `.qa-evidence/R41/verify_candidate.py`, `.qa-evidence/R24/export_dispatch.py` and the managed native runner `.qa-evidence/R41/run_profile_native.py <dispatcher-directory> <fresh-evidence-subdirectory>`. Full native faults use the existing R25 and R26 custody runners.

| Evidence under `.qa-evidence/R41/` | SHA-256 |
|---|---|
| `qualification-retry/source.json` | `49c4daef8bfd9c3dcf0cbdd696dd111dc9f3b54bc67994d2eb11bcd2571a32a1` |
| `qualification-retry/gut.xml` | `944070038afbfdb916608ded7a07222f5e036b08527ebe876b4d70f28f6df3c8` |
| `qualification-retry/player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `native-verification/dispatch-source.json` | `11e29052c286a4cabf0accec37e1faa5e810e90b023a95cbe3c0ada30c32d276` |
| `native-verification/normal-profile/platform-profile.json` | `7cceaad8293954ca94b4c278eb1d979cf7c4dbc0d740c479f28820ed2fd73abd` |
| `native-verification/normal-profile/rendered/reopen.png` | `51e618f5758835102f4c43ff00dbbca929dadcafc279378ec25d9bef5becec53` |
| `native-verification/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native-verification/application-custody.json` | `365d394d110f0185906eabe4b0954d39043c7e489318319a83383ab61fc0435d` |
| `native-verification/summary.json` | `3c1ea2882ffc5daa7f28baf17b1dc50ebb7e4793b97ebce3932dff2705276196` |
| `run_profile_native.py` | `f76ffc64c1ca4897d3113e8bcfa777396150120cbfa18475548f026e5a7c4cf8` |

The successful cold retry supersedes the first managed cold wrapper failure caused by an isolated Windows shell folder. The corrected Dev export supersedes the earlier fixture script diagnostic. The final native runner distinguished the deliberate competing-open SQLite error from unexpected diagnostics. The three original failure logs remain outside those jobs' disposable scratch.

```text
Storage job closed 82ebdf85e6184b09ace08af6fdf8e2ee complete
Storage job closed 1cb1c985e0e9401b9c87eeb9c3d3d7cb complete
Storage job closed afd347737e064a36bd16f8db57fe123e complete
```

The managed cleanup receipt `cleanup-c1d6317c09e34814b0a10663f150b5cc.json` confirms deletion of those three exact scratch directories and 66,303 logical bytes. D: had 37,875,851,264 bytes free at the following probe. The review worktree and cited writer evidence remain available.
