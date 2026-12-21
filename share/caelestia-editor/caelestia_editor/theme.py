"""Dynamic Material 3 CSS theme synced live with Caelestia Shell state."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Callable

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gdk, Gio, GLib, Gtk

SCHEME_PATH = Path.home() / ".local/state/caelestia/scheme.json"

DEFAULT_COLOURS: dict[str, str] = {
    "surface": "120d10",
    "surfaceDim": "120d10",
    "surfaceBright": "393136",
    "surfaceContainerLowest": "0d090b",
    "surfaceContainerLow": "1c1519",
    "surfaceContainer": "21191e",
    "surfaceContainerHigh": "2c2328",
    "surfaceContainerHighest": "372d33",
    "onSurface": "f2e1ea",
    "onSurfaceVariant": "d4c2cc",
    "outline": "9d8c96",
    "outlineVariant": "50454c",
    "primary": "e9b8d8",
    "onPrimary": "46243d",
    "primaryContainer": "6c4762",
    "onPrimaryContainer": "ffd8f1",
    "secondary": "d7c0ce",
    "secondaryContainer": "52414c",
    "onSecondaryContainer": "f4dce9",
    "tertiary": "f2b9a5",
    "tertiaryContainer": "643b2e",
    "onTertiaryContainer": "ffdbd0",
    "error": "ffb4ab",
    "onError": "690005",
}


def _hex(c: dict[str, str], k: str) -> str:
    return f"#{(c.get(k) or DEFAULT_COLOURS[k]).lstrip('#')}"


def _rgba(c: dict[str, str], k: str, alpha: float) -> str:
    v = (c.get(k) or DEFAULT_COLOURS[k]).lstrip("#")
    r, g, b = int(v[0:2], 16), int(v[2:4], 16), int(v[4:6], 16)
    return f"rgba({r}, {g}, {b}, {alpha:.3f})"


def read_scheme() -> tuple[str, dict[str, str]]:
    try:
        data = json.loads(SCHEME_PATH.read_text(encoding="utf-8"))
        mode = str(data.get("mode", "dark"))
        colours = {**DEFAULT_COLOURS, **data.get("colours", {})}
        return mode, colours
    except Exception:
        return "dark", dict(DEFAULT_COLOURS)


def build_css(mode: str, c: dict[str, str]) -> str:
    is_light = mode == "light"
    border_alpha = 0.24 if is_light else 0.16
    return f"""
window, .shot-window {{
    background-color: {_hex(c, "surface")};
    color: {_hex(c, "onSurface")};
    font-family: "Google Sans Flex", "Rubik", sans-serif;
    font-size: 13px;
}}

headerbar.shot-header {{
    background-color: {_hex(c, "surfaceContainerLow")};
    border-bottom: 1px solid {_rgba(c, "outlineVariant", border_alpha)};
    box-shadow: none;
    padding: 4px 10px;
    min-height: 46px;
}}

.shot-pill-bar {{
    background-color: {_hex(c, "surfaceContainer")};
    border: 1px solid {_rgba(c, "outlineVariant", border_alpha)};
    border-radius: 999px;
    padding: 3px 4px;
}}

button.shot-tool {{
    background: transparent;
    color: {_hex(c, "onSurfaceVariant")};
    border: 1px solid transparent;
    border-radius: 999px;
    min-width: 30px;
    min-height: 30px;
    padding: 3px 8px;
    font-weight: 500;
    transition: all 140ms ease;
}}

button.shot-tool:hover {{
    background-color: {_rgba(c, "onSurface", 0.08)};
    color: {_hex(c, "onSurface")};
}}

button.shot-tool:checked {{
    background-color: {_hex(c, "primaryContainer")};
    color: {_hex(c, "onPrimaryContainer")};
    border-color: {_rgba(c, "primary", 0.45)};
}}

button.shot-action {{
    background-color: {_hex(c, "surfaceContainerHigh")};
    color: {_hex(c, "onSurface")};
    border: 1px solid {_rgba(c, "outlineVariant", border_alpha)};
    border-radius: 999px;
    padding: 4px 12px;
    font-size: 12.5px;
    font-weight: 600;
    min-height: 30px;
}}

button.shot-action:hover {{
    background-color: {_hex(c, "surfaceContainerHighest")};
}}

button.shot-action:checked {{
    background-color: {_hex(c, "primaryContainer")};
    color: {_hex(c, "onPrimaryContainer")};
    border-color: {_rgba(c, "primary", 0.45)};
}}

button.shot-primary {{
    background-color: {_hex(c, "primary")};
    color: {_hex(c, "onPrimary")};
    border: none;
    border-radius: 999px;
    padding: 4px 14px;
    font-size: 12.5px;
    font-weight: 600;
    min-height: 30px;
}}

button.shot-primary:hover {{
    opacity: 0.92;
}}

.shot-canvas-well {{
    background-color: {_hex(c, "surfaceContainerLowest")};
}}

.shot-sidebar {{
    background-color: {_hex(c, "surfaceContainerLow")};
    border-left: 1px solid {_rgba(c, "outlineVariant", border_alpha)};
}}

.shot-card {{
    background-color: {_hex(c, "surfaceContainer")};
    border: 1px solid {_rgba(c, "outlineVariant", border_alpha)};
    border-radius: 14px;
    padding: 11px 12px;
}}

.shot-bottom-bar {{
    background-color: {_hex(c, "surfaceContainerLow")};
    border-top: 1px solid {_rgba(c, "outlineVariant", border_alpha)};
    padding: 5px 14px;
}}

.shot-section-title {{
    color: {_hex(c, "primary")};
    font-size: 10.5px;
    font-weight: 700;
    letter-spacing: 0.08em;
}}

.shot-field-label {{
    color: {_hex(c, "onSurface")};
    font-size: 12px;
    font-weight: 500;
}}

.shot-muted {{
    color: {_hex(c, "onSurfaceVariant")};
    font-size: 11.5px;
}}

button.shot-chip {{
    background-color: {_hex(c, "surfaceContainerHigh")};
    color: {_hex(c, "onSurfaceVariant")};
    border: 1px solid {_rgba(c, "outlineVariant", border_alpha)};
    border-radius: 10px;
    padding: 4px 8px;
    font-size: 11.5px;
    font-weight: 500;
    min-height: 28px;
}}

button.shot-chip:hover {{
    background-color: {_hex(c, "surfaceContainerHighest")};
    color: {_hex(c, "onSurface")};
}}

button.shot-chip:checked {{
    background-color: {_hex(c, "primaryContainer")};
    color: {_hex(c, "onPrimaryContainer")};
    border-color: {_rgba(c, "primary", 0.55)};
}}

button.shot-swatch {{
    border-radius: 999px;
    min-width: 28px;
    min-height: 28px;
    padding: 0;
    border: 2px solid {_rgba(c, "onSurface", 0.18)};
    transition: all 120ms ease;
}}

button.shot-swatch:hover {{
    border-color: {_rgba(c, "onSurface", 0.55)};
}}

button.shot-swatch:checked {{
    border: 2.5px solid {_hex(c, "onSurface")};
    box-shadow: 0 0 0 2px {_hex(c, "primary")};
}}

button.shot-custom-swatch {{
    border-radius: 999px;
    min-width: 28px;
    min-height: 28px;
    padding: 0;
    background-color: {_hex(c, "surfaceContainerHighest")};
    color: {_hex(c, "onSurface")};
    border: 1.5px dashed {_rgba(c, "outline", 0.7)};
    font-size: 14px;
    font-weight: 700;
}}

button.shot-custom-swatch:hover {{
    border-color: {_hex(c, "primary")};
    color: {_hex(c, "primary")};
}}

scale trough {{
    background-color: {_hex(c, "surfaceContainerHighest")};
    min-height: 4px;
    border-radius: 999px;
}}

scale highlight {{
    background-color: {_hex(c, "primary")};
    border-radius: 999px;
}}

scale slider {{
    background-color: {_hex(c, "primary")};
    min-width: 14px;
    min-height: 14px;
    border-radius: 999px;
    margin: -5px;
}}
"""


class CaelestiaThemeSync:
    """Applies live Material 3 CSS and monitors scheme.json changes."""

    def __init__(self, on_change: Callable[[str, dict[str, str]], None] | None = None) -> None:
        self._provider = Gtk.CssProvider()
        self._on_change = on_change
        display = Gdk.Display.get_default()
        if display is not None:
            Gtk.StyleContext.add_provider_for_display(
                display,
                self._provider,
                Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
            )
        self._monitor = None
        self.reload()
        self._watch()

    def reload(self) -> tuple[str, dict[str, str]]:
        mode, colours = read_scheme()
        mgr = Adw.StyleManager.get_default()
        mgr.set_color_scheme(
            Adw.ColorScheme.FORCE_LIGHT if mode == "light" else Adw.ColorScheme.FORCE_DARK
        )
        self._provider.load_from_string(build_css(mode, colours))
        if self._on_change:
            self._on_change(mode, colours)
        return mode, colours

    def _watch(self) -> None:
        if not SCHEME_PATH.parent.exists():
            return
        gfile = Gio.File.new_for_path(str(SCHEME_PATH))
        self._monitor = gfile.monitor_file(Gio.FileMonitorFlags.NONE, None)
        self._monitor.connect("changed", self._on_fs_event)

    def _on_fs_event(self, *_args: object) -> None:
        GLib.idle_add(lambda: (self.reload(), False)[1])
