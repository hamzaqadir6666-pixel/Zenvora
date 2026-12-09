"""Build-time license selection tests; no internet or real model needed."""
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('fetch_assets', Path(__file__).parents[1] / 'scripts' / 'fetch_assets.py')
assets = importlib.util.module_from_spec(spec)
spec.loader.exec_module(assets)


class ModelLicenseTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / 'licenses').mkdir()
        self.patch = patch.object(assets, 'ROOT', self.root)
        self.patch.start()
        self.addCleanup(self.patch.stop)

    def test_declared_apache_without_file_gets_verified_canonical_text_and_notice(self):
        info = {'sha': 'a' * 40, 'siblings': [], 'cardData': {'license': 'apache-2.0'}}
        source = assets.install_model_license(info)
        self.assertIn('261eeb9', source)
        self.assertEqual(assets.digest(self.root / 'licenses/model-LICENSE'), 'c71d239df91726fc519c6eb72d318ec65820627232b2f796219e87dcf35d0ab4')
        self.assertIn('a' * 40, (self.root / 'licenses/model-NOTICE').read_text(encoding='utf-8'))

    def test_missing_or_different_declaration_is_not_guessed(self):
        for card in [{}, {'license': 'mit'}, {'license': None}]:
            with self.subTest(card=card), self.assertRaisesRegex(ValueError, 'refusing to package'):
                assets.install_model_license({'sha': 'b' * 40, 'siblings': [], 'cardData': card})
        self.assertFalse((self.root / 'licenses/model-LICENSE').exists())

    def test_upstream_license_file_is_preferred(self):
        info = {'sha': 'c' * 40, 'siblings': [{'rfilename': 'LICENSE'}]}
        with patch.object(assets, 'download') as download:
            source = assets.install_model_license(info)
            self.assertIn('/' + 'c' * 40 + '/LICENSE', source)
            download.assert_called_once_with(source, self.root / 'licenses/model-LICENSE')


if __name__ == '__main__':
    unittest.main()
