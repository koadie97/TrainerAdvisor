"""Offline checks for the issue forms and the links shipped with the addon."""

import re
import unittest
from pathlib import Path
from urllib.parse import parse_qs, urlsplit
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[1]
TEMPLATE_DIR = ROOT / ".github" / "ISSUE_TEMPLATE"
EXPECTED_FORMS = {"wrong-tag.yml", "x1-feature.yml", "x2-translate.yml"}
ISSUE_URL = re.compile(
    r"https://github\.com/koadie97/TrainerAdvisor/issues/new\?[^\s<>`)\"']+"
)


def linked_templates(document):
    return {
        template
        for url in ISSUE_URL.findall(document)
        for template in parse_qs(urlsplit(url).query, keep_blank_values=True).get(
            "template", ()
        )
    }


class IssueFormTests(unittest.TestCase):
    def test_wrong_tag_keeps_its_filename_and_sorts_first(self):
        forms = sorted(
            path.name
            for path in TEMPLATE_DIR.iterdir()
            if path.is_file()
            and path.suffix in {".yml", ".yaml", ".md"}
            and path.name != "config.yml"
        )
        self.assertTrue(forms, "No issue templates found")
        self.assertEqual(forms[0], "wrong-tag.yml")
        self.assertEqual(
            [name for name in forms if name in EXPECTED_FORMS],
            ["wrong-tag.yml", "x1-feature.yml", "x2-translate.yml"],
        )

    def assert_form_links(self, document):
        templates = linked_templates(document)
        self.assertSetEqual(templates, EXPECTED_FORMS)
        for template in sorted(templates):
            with self.subTest(template=template):
                self.assertTrue((TEMPLATE_DIR / template).is_file())

    def test_repository_readmes_link_to_the_current_forms(self):
        for name in ("README.md", "README.txt"):
            with self.subTest(readme=name):
                self.assert_form_links((ROOT / name).read_text(encoding="utf-8"))

    def test_downloaded_readme_links_to_the_current_forms(self):
        with ZipFile(ROOT / "download" / "TrainerAdvisor.zip") as archive:
            document = archive.read("TrainerAdvisor/README.txt").decode("utf-8")
        self.assert_form_links(document)
