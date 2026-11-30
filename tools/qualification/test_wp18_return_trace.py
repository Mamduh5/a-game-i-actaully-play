"""Counterexamples for the return-trace verdict. Run with Python unittest."""

import copy
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

from verify_wp25_native_passage import valid_walk_return


class ReturnTraceTests(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.evidence = Path(scratch.name)
        (self.evidence / "host-scope").mkdir()
        self.trace = self.evidence / "host-scope" / "return.json"
        self.realm = "silent_garden"
        self.resident = "spawn/7:arrival/1"
        self.later = "spawn/10:after_exit/802"
        shared = {"exit_tick": 772, "final_tick": 832, "reentry_tick": 833, "final_ack": 5,
                  "legs": [[259, 3, 128, 128], [515, 4, 384, 128], [771, 5, 640, 128]],
                  "reentry_hp": {self.resident: 20, self.later: 14}}
        self.host = dict(copy.deepcopy(shared), spawned_while_empty=802, stale_exit_refused=True,
                         resident_retained=True, later_resident=True)
        self.guest = dict(copy.deepcopy(shared), exit_cell_retained=True, returned=True)
        self.world = {"tick": 833, "opportunities": {"after_exit": 862}, "actors": {
            "host": ["overworld"], "guest": [self.realm, 1, "20", 0, 128, 384, "entry"],
            self.resident: [self.realm, 1, "20", 0], self.later: [self.realm, 1, "14", 0]}}
        self.save()

    def save(self):
        facts = {k: v for k, v in self.host.items() if k != "world_digest"}
        self.trace.write_bytes(json.dumps({"state": self.world, "return": facts}).encode())
        self.host["world_digest"] = hashlib.sha256(self.trace.read_bytes()).hexdigest()

    def passes(self):
        return valid_walk_return(self.evidence, self.host, self.guest, self.realm, False)

    def test_saved_control_and_rendered_capture(self):
        self.assertTrue(self.passes())
        self.assertFalse(valid_walk_return(self.evidence, self.host, self.guest, self.realm, True))

    @unittest.skipUnless(shutil.which("magick"), "The approved ImageMagick decoder is required")
    def test_rendered_capture_requires_a_complete_png_decode(self):
        output = self.evidence / "guest-scope" / "overworld-return.png"
        output.parent.mkdir()
        subprocess.run(["magick", "-size", "16x9", "xc:cyan", output], check=True)
        self.assertTrue(valid_walk_return(self.evidence, self.host, self.guest, self.realm, True))
        original = output.read_bytes()
        for invalid in (b"", original[:32], original[:-12]):
            with self.subTest(length=len(invalid)):
                output.write_bytes(invalid)
                self.assertFalse(valid_walk_return(self.evidence, self.host, self.guest, self.realm, True))

    def test_matching_peer_claims_must_match_the_saved_host_facts(self):
        self.host["legs"][1][0] += 1
        self.guest["legs"] = copy.deepcopy(self.host["legs"])
        self.assertFalse(self.passes())

    def test_rehashed_consensus_on_wrong_route_cannot_pass(self):
        for field, wrong in [(0, 259), (1, 3), (2, 128)]:
            with self.subTest(field=field):
                old = self.host["legs"][1][field]
                self.host["legs"][1][field] = self.guest["legs"][1][field] = wrong
                self.save()
                self.assertFalse(self.passes())
                self.host["legs"][1][field] = self.guest["legs"][1][field] = old

    def test_rehashed_world_must_corroborate_life_health_realm_position_and_clock(self):
        for actor, index, wrong in [(self.later, 2, "20"), (self.resident, 1, 2),
                                    (self.resident, 0, "overworld"), ("guest", 4, 0),
                                    ("guest", 2, "0"), ("guest", 1, 0), ("guest", 3, 1)]:
            with self.subTest(actor=actor, index=index):
                row = self.world["actors"][actor]
                old, row[index] = row[index], wrong
                self.save()
                self.assertFalse(self.passes())
                row[index] = old
        self.world["opportunities"]["after_exit"] += 1
        self.save()
        self.assertFalse(self.passes())

    def test_unreadable_missing_or_substituted_trace_fails(self):
        self.trace.write_bytes(b"{")
        self.assertFalse(self.passes())
        self.host["world_digest"] = hashlib.sha256(b"{").hexdigest()
        self.assertFalse(self.passes())
        self.trace.unlink()
        self.assertFalse(self.passes())


if __name__ == "__main__":
    unittest.main()
