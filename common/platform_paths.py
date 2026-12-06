"""Where Chrome, LibreOffice and system fonts live on a Mac, on Windows and on Linux.

Every function takes the platform and environment as arguments so tests can ask "what would Windows do"
on any machine. Nothing here starts a program or writes a file.
"""
from __future__ import annotations

import os
import sys
from pathlib import Path


def _windows_roots(env) -> list[str]:
    """Program Files, Program Files (x86) and the per-user install folder, in that order."""
    return [env[key] for key in ('ProgramFiles', 'ProgramFiles(x86)', 'LOCALAPPDATA') if env.get(key)]


def chrome_candidates(platform: str = sys.platform, env=os.environ) -> list[str]:
    if platform == 'win32':
        return [str(Path(root, 'Google', 'Chrome', 'Application', 'chrome.exe')) for root in _windows_roots(env)]
    if platform == 'darwin':
        app = 'Google Chrome.app/Contents/MacOS/Google Chrome'
        return ['/Applications/' + app, str(Path.home() / 'Applications' / app)]
    return ['/usr/bin/google-chrome', '/usr/bin/google-chrome-stable', '/usr/bin/chromium', '/usr/bin/chromium-browser']


def find_chrome(platform: str = sys.platform, env=os.environ) -> str:
    """The Chrome program, or '' when it is not installed. CHROME in the environment wins."""
    for candidate in (env.get('CHROME', ''), *chrome_candidates(platform, env)):
        if candidate and Path(candidate).is_file():
            return candidate
    return ''


def soffice_candidates(platform: str = sys.platform, env=os.environ) -> list[str]:
    if platform == 'win32':
        return [str(Path(root, 'LibreOffice', 'program', 'soffice.exe')) for root in _windows_roots(env)[:2]]
    if platform == 'darwin':
        return ['/Applications/LibreOffice.app/Contents/MacOS/soffice', '/opt/homebrew/bin/soffice', '/usr/local/bin/soffice']
    return ['/usr/bin/soffice', '/usr/local/bin/soffice', '/usr/bin/libreoffice']


def font_dirs(platform: str = sys.platform, env=os.environ) -> list[Path]:
    if platform == 'win32':
        dirs = [Path(env.get('WINDIR') or env.get('SystemRoot') or r'C:\Windows', 'Fonts')]
        if env.get('LOCALAPPDATA'):
            dirs.append(Path(env['LOCALAPPDATA'], 'Microsoft', 'Windows', 'Fonts'))  # fonts installed "for me only"
        return dirs
    if platform == 'darwin':
        return [Path('/System/Library/Fonts/Supplemental'), Path('/System/Library/Fonts'), Path('/Library/Fonts'),
                Path.home() / 'Library' / 'Fonts']
    return [Path('/usr/share/fonts'), Path('/usr/local/share/fonts'), Path.home() / '.fonts']


def find_font(*names: str, platform: str = sys.platform, env=os.environ) -> Path | None:
    """The first installed file among `names` (file names such as 'msyh.ttc'), searching every font folder."""
    for name in names:
        for folder in font_dirs(platform, env):
            path = folder / name
            if path.is_file():
                return path
    return None

