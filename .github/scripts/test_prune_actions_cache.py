import contextlib
from datetime import datetime, timedelta, timezone
import io
import unittest
from unittest.mock import Mock, patch
from urllib.error import HTTPError

from prune_actions_cache import Cache, GitHub, main, plan


NOW = datetime(2026, 12, 28, tzinfo=timezone.utc)
MAIN = "refs/heads/main"


def cache(cache_id, key, age, *, accessed=None, ref=MAIN, version="v"):
    return Cache(
        cache_id, key, ref, version, 1024,
        NOW - timedelta(hours=age),
        NOW - timedelta(hours=age if accessed is None else accessed),
    )


def cas(hour, compiler="a" * 16, platform="ci-linux-x64"):
    return f"pion-packages-cas-{platform}-{compiler}-{'b' * 16}-none-2026-12-26-h{hour:02}"


class PlanTests(unittest.TestCase):
    def candidates(self, caches, keep=2):
        return [entry.id for entry, _ in plan(caches, {MAIN, "refs/heads/live"}, MAIN, NOW, 24, keep)]

    def test_retains_newest_generations_by_creation_within_each_family(self):
        entries = [
            cache(1, cas(0), 60, accessed=30),
            cache(2, cas(4, "c" * 16), 50),
            cache(3, cas(8), 40),
            cache(4, cas(0, platform="sqlite-platforms-linux-arm64"), 60),
            cache(5, cas(0), 60, version="different-paths"),
        ]
        self.assertEqual(self.candidates(entries), [1])
        self.assertEqual(self.candidates(entries, keep=1), [2, 1])

    def test_recent_creation_and_recent_access_protect_even_orphans(self):
        gone = "refs/heads/gone"
        self.assertEqual(self.candidates([
            cache(1, cas(0), 3, ref=gone),
            cache(2, cas(4), 150, accessed=3, ref=gone),
            cache(3, cas(8), 150, accessed=24, ref=gone),
            cache(4, cas(12), 150, accessed=25, ref=gone),
        ]), [4])

    def test_default_branch_keeps_latest_stale_static_generation(self):
        self.assertEqual(self.candidates([
            cache(1, "openssl-3.5.10-Linux-X64-static-v1", 110),
            cache(2, "quic-interop-go-v2-Linux-X64-" + "a" * 64, 110),
            cache(3, "quic-interop-go-v2-Linux-X64-" + "b" * 64, 100),
            cache(4, "quic-interop-go-v2-Linux-X64-" + "c" * 64, 90),
        ]), [2, 3])

    def test_stale_cas_and_non_default_branch_entries_expire(self):
        self.assertEqual(self.candidates([
            cache(1, cas(20), 98),
            cache(2, "pinyin-data-" + "a" * 64, 90, ref="refs/heads/live"),
            cache(3, "quic-interop-go-Linux-X64-" + "a" * 64, 25, ref="refs/heads/gone"),
            cache(4, "unrecognised-key", 80, ref="refs/pull/1/merge"),
        ]), [1, 2, 4, 3])

    def test_existing_branch_is_not_orphaned(self):
        self.assertEqual(self.candidates([
            cache(1, "custom", 26, ref="refs/heads/live"),
            cache(2, "custom", 26, ref="refs/heads/deleted"),
        ]), [2])

    def test_proofs_package_and_lake_families_keep_newest_two_and_stay_separate(self):
        aeneas = "a" * 40
        other_aeneas = "b" * 40
        seed = "proofs-seed-v2"
        other_seed = "proofs-seed-v3"
        entries = [
            # proofs-packages-v4 and v5 are separate families.
            cache(1, f"proofs-packages-v4-Linux-X64-{aeneas}-{'1' * 64}", 60),
            cache(2, f"proofs-packages-v4-Linux-X64-{aeneas}-{'2' * 64}", 50),
            cache(3, f"proofs-packages-v4-Linux-X64-{aeneas}-{'3' * 64}", 40),
            cache(4, f"proofs-packages-v5-Linux-X64-{aeneas}-{'1' * 64}", 60),
            cache(5, f"proofs-packages-v5-Linux-X64-{aeneas}-{'2' * 64}", 50),
            cache(6, f"proofs-packages-v5-Linux-X64-{aeneas}-{'3' * 64}", 40),
            # proofs-lake-v1 keeps newest 2 across seed/Aeneas upgrades on the same runner.
            cache(7, f"proofs-lake-v1-Linux-X64-{aeneas}-{seed}-{'1' * 40}-101-1", 60),
            cache(8, f"proofs-lake-v1-Linux-X64-{aeneas}-{other_seed}-{'2' * 40}-102-1", 50),
            cache(9, f"proofs-lake-v1-Linux-X64-{other_aeneas}-{seed}-{'3' * 40}-103-2", 40),
            cache(10, f"proofs-lake-v1-Linux-X64-{aeneas}-{seed}-{'4' * 40}-104-1", 30),
            # proofs-sqlite-lake-v1 is separate from proofs-lake-v1.
            cache(11, f"proofs-sqlite-lake-v1-Linux-X64-{aeneas}-{seed}-{'1' * 40}-201-1", 60),
            cache(12, f"proofs-sqlite-lake-v1-Linux-X64-{aeneas}-{seed}-{'2' * 40}-202-1", 50),
            cache(13, f"proofs-sqlite-lake-v1-Linux-X64-{aeneas}-{seed}-{'3' * 40}-203-1", 40),
        ]
        self.assertEqual(sorted(self.candidates(entries)), [1, 4, 7, 8, 11])
        self.assertEqual(sorted(self.candidates(entries, keep=1)), [1, 2, 4, 5, 7, 8, 9, 11, 12])


class CommandTests(unittest.TestCase):
    def setUp(self):
        self.api = Mock()
        self.entries = [cache(1, cas(0), 160), cache(2, cas(4), 140)]
        self.api.caches.return_value = self.entries
        self.api.branch_refs.return_value = {MAIN}
        self.api.refresh.side_effect = lambda entry: entry

    def run_main(self, *args):
        output = io.StringIO()
        with (
            patch("prune_actions_cache.GitHub", return_value=self.api),
            patch.dict("os.environ", {"GITHUB_TOKEN": "test", "GITHUB_REPOSITORY": "test/test"}),
            patch("prune_actions_cache.datetime") as clock,
            contextlib.redirect_stdout(output),
            contextlib.redirect_stderr(output),
        ):
            clock.now.return_value = NOW
            status = main(list(args))
        return status, output.getvalue()

    def test_dry_run_never_deletes(self):
        status, output = self.run_main("--dry-run")
        self.assertEqual(status, 0)
        self.assertIn("planned=2", output)
        self.api.delete.assert_not_called()
        self.api.refresh.assert_not_called()

    def test_max_deletes_caps_oldest_first(self):
        status, output = self.run_main("--max-deletes", "1")
        self.assertEqual(status, 0)
        self.assertIn("eligible=2 planned=1", output)
        self.api.delete.assert_called_once_with(1)

    def test_refresh_protects_a_cache_hit_after_planning(self):
        self.api.refresh.side_effect = [
            cache(1, cas(0), 160, accessed=1),
            self.entries[1],
        ]
        status, output = self.run_main()
        self.assertEqual(status, 0)
        self.assertIn("skipped=1", output)
        self.api.delete.assert_called_once_with(2)

    def test_delete_404_skips_evicted_cache_and_continues(self):
        self.api.refresh.side_effect = [self.entries[0], None, self.entries[1]]
        self.api.delete.side_effect = [
            HTTPError("url", 404, "Not Found", {}, None), None,
        ]
        status, output = self.run_main()
        self.assertEqual(status, 0)
        self.assertIn("already gone", output)
        self.assertIn("deleted=1 deleted_bytes=1024 skipped=1 failed=0", output)
        self.assertEqual([call.args for call in self.api.delete.call_args_list], [(1,), (2,)])

    def test_refresh_404_fails_without_deleting(self):
        self.api.refresh.side_effect = HTTPError("url", 404, "Not Found", {}, None)
        status, output = self.run_main()
        self.assertEqual(status, 1)
        self.assertIn("failed=1", output)
        self.api.delete.assert_not_called()

    def test_delete_errors_are_visible_and_nonzero(self):
        # The cache remains visible after the 404, so it was not evicted.
        for code in (403, 404, 500):
            with self.subTest(code=code):
                self.api.delete.reset_mock()
                self.api.delete.side_effect = HTTPError("url", code, "API error", {}, None)
                status, output = self.run_main()
                self.assertEqual(status, 1)
                self.assertIn(f"HTTP Error {code}", output)
                self.assertIn("deleted=0", output)
                self.assertIn("failed=1", output)
                self.api.delete.assert_called_once_with(1)

    def test_incomplete_inventory_is_nonzero_and_never_deletes(self):
        self.api.branch_refs.side_effect = TimeoutError("branch listing timed out")
        status, output = self.run_main()
        self.assertEqual(status, 1)
        self.assertIn("branch listing timed out", output)
        self.api.delete.assert_not_called()


class ApiTests(unittest.TestCase):
    def test_paginates_and_deduplicates_cache_ids(self):
        item = dict(
            id=1, key=cas(0), ref=MAIN, version="v", size_in_bytes=100,
            created_at="2026-12-26T00:00:00Z", last_accessed_at="2026-12-26T00:00:00Z",
        )
        api = GitHub("test", "test/test")
        with patch.object(api, "request", side_effect=[
            {"actions_caches": [item] * 100}, {"actions_caches": [item, {**item, "id": 2}]},
        ]) as request:
            self.assertEqual([entry.id for entry in api.caches()], [1, 2])
        self.assertIn("page=2", request.call_args.args[0])


if __name__ == "__main__":
    unittest.main()
