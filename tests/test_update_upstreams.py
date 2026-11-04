import importlib.util
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('update_upstreams', ROOT / 'src/update_upstreams.py')
updater = importlib.util.module_from_spec(spec)
spec.loader.exec_module(updater)


class UpstreamUpdateTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        (self.root / 'nerd').mkdir()
        (self.root / 'Dockerfile').write_text('ARG IOSEVKA_VERSION=34.9.1\n')
        (self.root / 'nerd/VERSION').write_text('3.5.1\n')
        (self.root / 'nerd/README.md').write_text(
            'Pinned upstream inputs: Nerd Fonts **3.5.1**, Iosevka **34.9.1**.\nKeep this.\n')

    def releases(self, iosevka='34.9.1', nerd='3.5.1', assets=True):
        return patch.object(updater, 'latest_release', side_effect=[
            (iosevka, {}),
            (nerd, {'assets': [{'name': 'FontPatcher.zip'}] if assets else []}),
        ])

    def test_current_and_older_releases_leave_files_untouched(self):
        before = {p: p.read_bytes() for p in self.root.rglob('*') if p.is_file()}
        for iosevka, nerd in [('34.9.1', '3.5.1'), ('34.8.0', '3.4.0')]:
            with self.releases(iosevka, nerd), patch.object(updater.subprocess, 'run') as run:
                self.assertFalse(updater.update(self.root))
                run.assert_not_called()
            self.assertEqual(before, {p: p.read_bytes() for p in before})

    def test_iosevka_only_updates_docker_and_guide(self):
        with self.releases(iosevka='34.10.0'), patch.object(updater.subprocess, 'run') as run:
            self.assertTrue(updater.update(self.root))
            run.assert_not_called()
        self.assertIn('34.10.0', (self.root / 'Dockerfile').read_text())
        self.assertIn('Iosevka **34.10.0**', (self.root / 'nerd/README.md').read_text())
        self.assertTrue((self.root / 'nerd/README.md').read_text().endswith('Keep this.\n'))

    def test_missing_bundle_does_not_update_any_pins(self):
        with self.releases(iosevka='35.0.0', nerd='3.6.0', assets=False):
            with self.assertRaisesRegex(ValueError, 'FontPatcher.zip'):
                updater.update(self.root)
        self.assertIn('34.9.1', (self.root / 'Dockerfile').read_text())
        self.assertEqual((self.root / 'nerd/VERSION').read_text(), '3.5.1\n')

    def test_failed_download_does_not_update_docker_or_guide(self):
        with self.releases(iosevka='35.0.0', nerd='3.6.0'):
            with patch.object(updater.subprocess, 'run', side_effect=subprocess.CalledProcessError(1, 'bash')):
                with self.assertRaises(subprocess.CalledProcessError):
                    updater.update(self.root)
        self.assertIn('34.9.1', (self.root / 'Dockerfile').read_text())
        self.assertIn('Iosevka **34.9.1**', (self.root / 'nerd/README.md').read_text())

    def test_api_failure_and_prerelease_are_rejected(self):
        for release in [
            {'tag_name': 'v3.6.0-rc1'},
            {'tag_name': 'v3.6.0', 'prerelease': True},
            {'tag_name': 'v3.6.0', 'draft': True},
        ]:
            result = subprocess.CompletedProcess([], 0, stdout=json.dumps(release))
            with patch.object(updater.subprocess, 'run', return_value=result):
                with self.assertRaises(ValueError):
                    updater.latest_release('owner/repo')
        with patch.object(updater.subprocess, 'run', side_effect=subprocess.CalledProcessError(1, 'gh')):
            with self.assertRaises(subprocess.CalledProcessError):
                updater.latest_release('owner/repo')

    def test_bundle_refresh_replaces_removed_assets_and_updates_both_pins(self):
        # Exercise the actual import script with a local release ZIP and a fake curl.
        import os
        bundle = self.root / 'FontPatcher.zip'
        with ZipFile(bundle, 'w') as zipped:
            for name in ['font-patcher', 'glyphnames.json', 'bin/new.py', 'src/glyphs/new.ttf']:
                zipped.writestr(name, 'fixture')
        tools = self.root / 'tools'
        tools.mkdir()
        curl = tools / 'curl'
        curl.write_text('#!' + sys.executable + '\nimport shutil, sys\n'
                        f'shutil.copyfile({str(bundle)!r}, sys.argv[sys.argv.index("-o") + 1])\n')
        curl.chmod(0o755)
        shutil.copyfile(ROOT / 'nerd/download_glyphs.sh', self.root / 'nerd/download_glyphs.sh')
        for name in ['bin', 'glyphs']:
            (self.root / 'nerd' / name).mkdir()
            (self.root / 'nerd' / name / 'obsolete').touch()
        with self.releases(iosevka='35.0.0', nerd='3.6.0'):
            with patch.dict(os.environ, {'PATH': str(tools) + os.pathsep + os.environ['PATH']}):
                self.assertTrue(updater.update(self.root))
        self.assertEqual((self.root / 'nerd/VERSION').read_text(), '3.6.0\n')
        self.assertIn('35.0.0', (self.root / 'Dockerfile').read_text())
        self.assertIn('Nerd Fonts **3.6.0**', (self.root / 'nerd/README.md').read_text())
        for name in ['bin', 'glyphs']:
            self.assertFalse((self.root / 'nerd' / name / 'obsolete').exists())
        self.assertTrue((self.root / 'nerd/glyphs/new.ttf').exists())


if __name__ == '__main__':
    unittest.main()
