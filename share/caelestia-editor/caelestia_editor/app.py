"""GTK4/Libadwaita UI for Caelestia Screenshot Studio."""

from __future__ import annotations

import datetime
import io
import math
import subprocess
import sys
from pathlib import Path
from typing import Any

import cairo
import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gdk, Gio, GLib, Gtk
from PIL import Image

from .renderer import (
    Annotation,
    FrameSettings,
    apply_redaction_to_pil,
    backdrop_stops,
    compose_final_image,
    draw_annotation_cairo,
    hex_to_rgba,
)
from .theme import CaelestiaThemeSync, read_scheme

SCREENSHOTS_DIR = Path.home() / "Pictures/Screenshots"
LAST_SHOT_PATH = Path.home() / ".local/state/caelestia/last-screenshot.png"

TOOLS: tuple[tuple[str, str, str], ...] = (
    ("select", "Select / Move", "V"),
    ("pen", "Freehand Pen", "B"),
    ("highlight", "Highlighter", "H"),
    ("arrow", "Arrow", "A"),
    ("line", "Line", "L"),
    ("rect", "Rectangle", "R"),
    ("ellipse", "Circle / Ellipse", "O"),
    ("text", "Text Label", "T"),
    ("step", "Step Counter (1, 2, 3...)", "N"),
    ("pixelate", "Pixelate Redact", "X"),
    ("blur", "Blur Redact", "U"),
    ("crop", "Crop Region", "C"),
)

PALETTE_SWATCHES: tuple[tuple[str, str], ...] = (
    ("#ff5252", "Crimson"),
    ("#ff9f43", "Amber"),
    ("#ffd166", "Gold"),
    ("#4ade80", "Emerald"),
    ("#38bdf8", "Sky"),
    ("#a78bfa", "Violet"),
    ("#ffffff", "White"),
    ("#16181d", "Ink"),
)


def _rounded_rect(cr: cairo.Context, x: float, y: float, w: float, h: float, r: float) -> None:
    r = max(0.0, min(r, abs(w) / 2.0, abs(h) / 2.0))
    cr.new_sub_path()
    cr.arc(x + w - r, y + r, r, -math.pi / 2.0, 0.0)
    cr.arc(x + w - r, y + h - r, r, 0.0, math.pi / 2.0)
    cr.arc(x + r, y + h - r, r, math.pi / 2.0, math.pi)
    cr.arc(x + r, y + r, r, math.pi, 3.0 * math.pi / 2.0)
    cr.close_path()


class ToolIcon(Gtk.DrawingArea):
    """Crisp theme-adaptive 18x18 Cairo vector icon for annotation tools."""

    def __init__(self, kind: str) -> None:
        super().__init__()
        self.kind = kind
        self.set_content_width(18)
        self.set_content_height(18)
        self.set_draw_func(self._draw)

    def _draw(self, _area: Gtk.DrawingArea, cr: cairo.Context, w: int, h: int) -> None:
        rgba = self.get_color()
        cr.set_source_rgba(rgba.red, rgba.green, rgba.blue, rgba.alpha)
        cr.set_line_width(1.7)
        cr.set_line_cap(cairo.LINE_CAP_ROUND)
        cr.set_line_join(cairo.LINE_JOIN_ROUND)

        k = self.kind
        if k == "select":
            cr.move_to(4, 2.5)
            cr.line_to(4, 14.5)
            cr.line_to(7.5, 11.2)
            cr.line_to(10.8, 15.8)
            cr.line_to(12.6, 14.8)
            cr.line_to(9.5, 10.4)
            cr.line_to(14.2, 10.2)
            cr.close_path()
            cr.fill()
        elif k == "pen":
            cr.move_to(3.5, 14.5)
            cr.curve_to(6.0, 9.0, 8.5, 13.5, 11.5, 7.0)
            cr.line_to(14.5, 3.5)
            cr.stroke()
        elif k == "highlight":
            cr.set_line_width(4.2)
            cr.move_to(3.5, 13.0)
            cr.line_to(14.5, 5.0)
            cr.stroke()
        elif k == "arrow":
            cr.move_to(3.5, 14.5)
            cr.line_to(14.5, 3.5)
            cr.stroke()
            cr.move_to(8.8, 3.5)
            cr.line_to(14.5, 3.5)
            cr.line_to(14.5, 9.2)
            cr.stroke()
        elif k == "line":
            cr.move_to(3.5, 14.5)
            cr.line_to(14.5, 3.5)
            cr.stroke()
        elif k == "rect":
            _rounded_rect(cr, 3.0, 4.0, 12.0, 10.0, 2.0)
            cr.stroke()
        elif k == "ellipse":
            cr.save()
            cr.translate(w / 2.0, h / 2.0)
            cr.scale(6.2, 5.0)
            cr.arc(0, 0, 1.0, 0, 2 * math.pi)
            cr.restore()
            cr.stroke()
        elif k == "text":
            cr.move_to(3.5, 4.0)
            cr.line_to(14.5, 4.0)
            cr.move_to(9.0, 4.0)
            cr.line_to(9.0, 14.8)
            cr.stroke()
        elif k == "step":
            cr.arc(9.0, 9.0, 6.4, 0, 2 * math.pi)
            cr.stroke()
            cr.move_to(7.8, 7.2)
            cr.line_to(9.2, 5.8)
            cr.line_to(9.2, 12.2)
            cr.stroke()
        elif k == "pixelate":
            for gx in (3, 7, 11):
                for gy in (3, 7, 11):
                    if (gx + gy) % 8 != 0:
                        cr.rectangle(gx, gy, 3.4, 3.4)
            cr.fill()
        elif k == "blur":
            cr.arc(9.0, 9.0, 6.2, 0, 2 * math.pi)
            cr.stroke()
            cr.set_source_rgba(rgba.red, rgba.green, rgba.blue, rgba.alpha * 0.45)
            cr.arc(9.0, 9.0, 3.4, 0, 2 * math.pi)
            cr.fill()
        elif k == "crop":
            cr.move_to(5.0, 2.5)
            cr.line_to(5.0, 13.0)
            cr.line_to(15.5, 13.0)
            cr.move_to(2.5, 5.0)
            cr.line_to(13.0, 5.0)
            cr.line_to(13.0, 15.5)
            cr.stroke()


class ShotCanvas(Gtk.DrawingArea):
    """Interactive vector + redaction + crop + Beautify live preview canvas."""

    def __init__(self, image: Image.Image, window: EditorWindow) -> None:
        super().__init__()
        self.win = window
        self.base_img: Image.Image = image.convert("RGBA")
        self.annotations: list[Annotation] = []
        self.frame = FrameSettings()
        self.tool: str = "arrow"
        self.color: str = "#ff5252"
        self.stroke_width: float = 4.0
        self.font_size: float = 20.0
        self.fill_shape: bool = False
        self.text_pill: bool = True
        self.next_step_num: int = 1
        self.selected_idx: int = -1

        self.user_zoom: float = 1.0
        self.pan_x: float = 0.0
        self.pan_y: float = 0.0
        self.shift_down: bool = False
        self.space_down: bool = False

        self._active_ann: Annotation | None = None
        self._crop_rect: tuple[float, float, float, float] | None = None
        self._drag_mode: str = ""
        self._drag_start_img: tuple[float, float] = (0.0, 0.0)
        self._pan_start: tuple[float, float] = (0.0, 0.0)
        self._cached_surface: cairo.ImageSurface | None = None
        self._undo_stack: list[tuple[Image.Image, list[Annotation], int]] = []
        self._redo_stack: list[tuple[Image.Image, list[Annotation], int]] = []

        self.set_hexpand(True)
        self.set_vexpand(True)
        self.set_focusable(True)
        self.set_draw_func(self._draw)
        self._rebuild_base_surface()

        # Left-click drag for tools / selection / crop
        drag = Gtk.GestureDrag()
        drag.set_button(1)
        drag.connect("drag-begin", self._on_drag_begin)
        drag.connect("drag-update", self._on_drag_update)
        drag.connect("drag-end", self._on_drag_end)
        self.add_controller(drag)

        # Middle-click drag for canvas panning
        pan_drag = Gtk.GestureDrag()
        pan_drag.set_button(2)
        pan_drag.connect("drag-begin", self._on_pan_begin)
        pan_drag.connect("drag-update", self._on_pan_update)
        self.add_controller(pan_drag)

        # Scroll wheel zoom
        scroll = Gtk.EventControllerScroll.new(Gtk.EventControllerScrollFlags.VERTICAL)
        scroll.connect("scroll", self._on_scroll)
        self.add_controller(scroll)

    def _rebuild_base_surface(self) -> None:
        work = self.base_img
        for ann in self.annotations:
            if ann.kind in ("pixelate", "blur"):
                work = apply_redaction_to_pil(work, ann)
        raw = work.tobytes("raw", "BGRA")
        w, h = work.size
        self._cached_surface = cairo.ImageSurface.create_for_data(
            bytearray(raw), cairo.FORMAT_ARGB32, w, h
        )

    def _push_undo(self) -> None:
        self._undo_stack.append(
            (self.base_img.copy(), [a.clone() for a in self.annotations], self.next_step_num)
        )
        if len(self._undo_stack) > 40:
            self._undo_stack.pop(0)
        self._redo_stack.clear()
        self.win.refresh_status()

    def undo(self) -> None:
        if not self._undo_stack:
            return
        self._redo_stack.append(
            (self.base_img.copy(), [a.clone() for a in self.annotations], self.next_step_num)
        )
        img, anns, step = self._undo_stack.pop()
        self.base_img = img
        self.annotations = anns
        self.next_step_num = step
        self.selected_idx = -1
        self._crop_rect = None
        self._rebuild_base_surface()
        self.queue_draw()
        self.win.refresh_status()

    def redo(self) -> None:
        if not self._redo_stack:
            return
        self._undo_stack.append(
            (self.base_img.copy(), [a.clone() for a in self.annotations], self.next_step_num)
        )
        img, anns, step = self._redo_stack.pop()
        self.base_img = img
        self.annotations = anns
        self.next_step_num = step
        self.selected_idx = -1
        self._crop_rect = None
        self._rebuild_base_surface()
        self.queue_draw()
        self.win.refresh_status()

    def clear_annotations(self) -> None:
        if not self.annotations:
            return
        self._push_undo()
        self.annotations.clear()
        self.selected_idx = -1
        self.next_step_num = 1
        self._rebuild_base_surface()
        self.queue_draw()
        self.win.refresh_status()

    def delete_selected(self) -> bool:
        if 0 <= self.selected_idx < len(self.annotations):
            self._push_undo()
            self.annotations.pop(self.selected_idx)
            self.selected_idx = -1
            self._rebuild_base_surface()
            self.queue_draw()
            self.win.refresh_status()
            return True
        return False

    def apply_crop(self) -> bool:
        if not self._crop_rect:
            return False
        x1, y1, x2, y2 = self._crop_rect
        w, h = self.base_img.size
        cx1 = max(0, min(w, int(round(min(x1, x2)))))
        cy1 = max(0, min(h, int(round(min(y1, y2)))))
        cx2 = max(0, min(w, int(round(max(x1, x2)))))
        cy2 = max(0, min(h, int(round(max(y1, y2)))))
        if cx2 - cx1 < 12 or cy2 - cy1 < 12:
            self._crop_rect = None
            self.queue_draw()
            return False
        self._push_undo()
        self.base_img = self.base_img.crop((cx1, cy1, cx2, cy2))
        for ann in self.annotations:
            ann.translate(-cx1, -cy1)
        self._crop_rect = None
        self._rebuild_base_surface()
        self.reset_view()
        self.win.refresh_status()
        return True

    def cancel_crop(self) -> None:
        if self._crop_rect is not None:
            self._crop_rect = None
            self.queue_draw()
            self.win.refresh_status()

    def reset_view(self) -> None:
        self.user_zoom = 1.0
        self.pan_x = 0.0
        self.pan_y = 0.0
        self.queue_draw()
        self.win.refresh_status()

    def _layout_metrics(self, view_w: int, view_h: int) -> tuple[float, float, float, float, float]:
        iw, ih = self.base_img.size
        pad = self.frame.padding if (self.frame.padding > 0 or self.frame.backdrop != "none") else 0
        total_w = iw + pad * 2
        total_h = ih + pad * 2
        margin = 28.0
        fit = min(
            max(0.1, (view_w - margin) / max(1, total_w)),
            max(0.1, (view_h - margin) / max(1, total_h)),
            1.6,
        )
        scale = fit * self.user_zoom
        frame_x = (view_w - total_w * scale) / 2.0 + self.pan_x
        frame_y = (view_h - total_h * scale) / 2.0 + self.pan_y
        img_x = frame_x + pad * scale
        img_y = frame_y + pad * scale
        return scale, frame_x, frame_y, img_x, img_y

    def _screen_to_img(self, sx: float, sy: float) -> tuple[float, float]:
        w = max(1, self.get_width())
        h = max(1, self.get_height())
        scale, _, _, img_x, img_y = self._layout_metrics(w, h)
        return (sx - img_x) / scale, (sy - img_y) / scale

    def _constrain_point(self, x1: float, y1: float, x2: float, y2: float) -> tuple[float, float]:
        if not self.shift_down:
            return x2, y2
        dx, dy = x2 - x1, y2 - y1
        if self.tool in ("rect", "ellipse", "pixelate", "blur"):
            side = max(abs(dx), abs(dy))
            return x1 + math.copysign(side, dx or 1), y1 + math.copysign(side, dy or 1)
        if self.tool in ("line", "arrow"):
            ang = round(math.atan2(dy, dx) / (math.pi / 4.0)) * (math.pi / 4.0)
            dist = math.hypot(dx, dy)
            return x1 + dist * math.cos(ang), y1 + dist * math.sin(ang)
        return x2, y2

    def _on_pan_begin(self, _g: Gtk.GestureDrag, _x: float, _y: float) -> None:
        self._pan_start = (self.pan_x, self.pan_y)

    def _on_pan_update(self, _g: Gtk.GestureDrag, dx: float, dy: float) -> None:
        self.pan_x = self._pan_start[0] + dx
        self.pan_y = self._pan_start[1] + dy
        self.queue_draw()

    def _on_scroll(self, _ctrl: Gtk.EventControllerScroll, _dx: float, dy: float) -> bool:
        factor = 1.12 if dy < 0 else (1.0 / 1.12)
        self.user_zoom = max(0.25, min(4.0, self.user_zoom * factor))
        self.queue_draw()
        self.win.refresh_status()
        return True

    def _on_drag_begin(self, _g: Gtk.GestureDrag, x: float, y: float) -> None:
        self.grab_focus()
        if self.space_down:
            self._drag_mode = "pan"
            self._pan_start = (self.pan_x, self.pan_y)
            return

        ix, iy = self._screen_to_img(x, y)
        self._drag_start_img = (ix, iy)

        if self.tool == "select":
            hit = -1
            for idx in range(len(self.annotations) - 1, -1, -1):
                if self.annotations[idx].hit_test(ix, iy):
                    hit = idx
                    break
            self.selected_idx = hit
            if hit >= 0:
                self._push_undo()
                self._drag_mode = "move"
                self._prev_move_pt = (ix, iy)
            else:
                self._drag_mode = ""
            self.queue_draw()
            return

        self.selected_idx = -1
        if self.tool == "step":
            self._drag_mode = ""
            self._push_undo()
            self.annotations.append(
                Annotation(
                    kind="step",
                    color=self.color,
                    font_size=self.font_size,
                    x1=ix,
                    y1=iy,
                    step_num=self.next_step_num,
                )
            )
            self.next_step_num += 1
            self.queue_draw()
            self.win.refresh_status()
            return

        if self.tool == "text":
            self._drag_mode = ""
            self.win.open_text_popover(x, y, ix, iy)
            return

        if self.tool == "crop":
            self._drag_mode = "crop"
            self._crop_rect = (ix, iy, ix, iy)
            self.queue_draw()
            return

        self._drag_mode = "draw"
        ann = Annotation(
            kind=self.tool,
            color=self.color,
            stroke_width=self.stroke_width,
            filled=self.fill_shape,
            font_size=self.font_size,
            text_pill=self.text_pill,
            x1=ix,
            y1=iy,
            x2=ix,
            y2=iy,
            points=[(ix, iy)] if self.tool in ("pen", "highlight") else [],
        )
        self._active_ann = ann
        self.queue_draw()

    def _on_drag_update(self, _g: Gtk.GestureDrag, dx: float, dy: float) -> None:
        if self._drag_mode == "pan":
            self.pan_x = self._pan_start[0] + dx
            self.pan_y = self._pan_start[1] + dy
            self.queue_draw()
            return

        sx, sy = _g.get_start_point()[1:]
        ix, iy = self._screen_to_img(sx + dx, sy + dy)

        if self._drag_mode == "move" and 0 <= self.selected_idx < len(self.annotations):
            mdx = ix - self._prev_move_pt[0]
            mdy = iy - self._prev_move_pt[1]
            self._prev_move_pt = (ix, iy)
            ann = self.annotations[self.selected_idx]
            ann.translate(mdx, mdy)
            if ann.kind in ("pixelate", "blur"):
                self._rebuild_base_surface()
            self.queue_draw()
            return

        if self._drag_mode == "crop":
            x1, y1 = self._drag_start_img
            self._crop_rect = (x1, y1, ix, iy)
            self.queue_draw()
            self.win.refresh_status()
            return

        if self._drag_mode == "draw" and self._active_ann is not None:
            if self._active_ann.kind in ("pen", "highlight"):
                lx, ly = self._active_ann.points[-1]
                if math.hypot(ix - lx, iy - ly) >= 2.0:
                    self._active_ann.points.append((ix, iy))
            else:
                cx, cy = self._constrain_point(self._active_ann.x1, self._active_ann.y1, ix, iy)
                self._active_ann.x2 = cx
                self._active_ann.y2 = cy
            self.queue_draw()

    def _on_drag_end(self, _g: Gtk.GestureDrag, dx: float, dy: float) -> None:
        if self._drag_mode == "crop":
            self._drag_mode = ""
            if self._crop_rect:
                x1, y1, x2, y2 = self._crop_rect
                if abs(x2 - x1) < 10 or abs(y2 - y1) < 10:
                    self._crop_rect = None
            self.queue_draw()
            self.win.refresh_status()
            return

        if self._drag_mode != "draw" or self._active_ann is None:
            self._drag_mode = ""
            return

        ann = self._active_ann
        self._active_ann = None
        self._drag_mode = ""

        valid = True
        if ann.kind not in ("pen", "highlight"):
            if math.hypot(ann.x2 - ann.x1, ann.y2 - ann.y1) < 4.0:
                valid = False
        if not valid:
            self.queue_draw()
            return

        self._push_undo()
        self.annotations.append(ann)
        if ann.kind in ("pixelate", "blur"):
            self._rebuild_base_surface()
        self.queue_draw()
        self.win.refresh_status()

    def _draw(self, _area: Gtk.DrawingArea, cr: cairo.Context, view_w: int, view_h: int) -> None:
        iw, ih = self.base_img.size
        scale, fx, fy, img_x, img_y = self._layout_metrics(view_w, view_h)
        pad = self.frame.padding if (self.frame.padding > 0 or self.frame.backdrop != "none") else 0
        total_w = iw + pad * 2
        total_h = ih + pad * 2

        # Subtle studio dot grid backdrop
        cr.save()
        dr, dg, db, _ = hex_to_rgba(f"#{self.win.scheme_colours.get('onSurface', 'f2e1ea')}")
        cr.set_source_rgba(dr, dg, db, 0.065)
        step = 20
        for gx in range(step // 2, view_w, step):
            for gy in range(step // 2, view_h, step):
                cr.rectangle(gx - 0.75, gy - 0.75, 1.5, 1.5)
        cr.fill()
        cr.restore()

        # Outer gradient / backdrop frame preview
        stops = backdrop_stops(self.frame.backdrop, self.win.scheme_colours)
        if stops is not None:
            r1, g1, b1, _ = hex_to_rgba(stops[0])
            r2, g2, b2, _ = hex_to_rgba(stops[1])
            pat = cairo.LinearGradient(fx, fy, fx + total_w * scale, fy + total_h * scale)
            pat.add_color_stop_rgb(0.0, r1, g1, b1)
            pat.add_color_stop_rgb(1.0, r2, g2, b2)
            cr.save()
            cr.set_source(pat)
            _rounded_rect(cr, fx, fy, total_w * scale, total_h * scale, 10.0)
            cr.fill()
            cr.restore()
        elif pad > 0:
            # Subtle checkerboard / frame outline for transparent padding
            cr.save()
            cr.set_source_rgba(1.0, 1.0, 1.0, 0.04)
            _rounded_rect(cr, fx, fy, total_w * scale, total_h * scale, 10.0)
            cr.fill_preserve()
            cr.set_source_rgba(1.0, 1.0, 1.0, 0.14)
            cr.set_line_width(1.0)
            cr.stroke()
            cr.restore()

        # Soft layered shadow preview when padding > 0
        rad_px = self.frame.radius * scale if (pad > 0 or stops is not None) else 0.0
        if self.frame.shadow > 0 and pad >= 4:
            a_base = min(0.45, (self.frame.shadow / 100.0) * 0.42)
            cr.save()
            for step_i in range(4):
                exp = (step_i + 1) * max(2.0, (self.frame.shadow / 100.0) * 5.0 * scale)
                cr.set_source_rgba(0.0, 0.0, 0.0, a_base * (0.35 / (step_i + 1)))
                _rounded_rect(
                    cr,
                    img_x - exp * 0.5,
                    img_y + exp * 0.35,
                    iw * scale + exp,
                    ih * scale + exp,
                    rad_px + exp * 0.4,
                )
                cr.fill()
            cr.restore()

        # Clip to rounded screenshot bounds & render cached image + vector annotations
        cr.save()
        if rad_px > 0:
            _rounded_rect(cr, img_x, img_y, iw * scale, ih * scale, rad_px)
            cr.clip()
        else:
            cr.rectangle(img_x, img_y, iw * scale, ih * scale)
            cr.clip()

        cr.translate(img_x, img_y)
        cr.scale(scale, scale)

        if self._cached_surface is not None:
            cr.set_source_surface(self._cached_surface, 0.0, 0.0)
            cr.get_source().set_filter(cairo.FILTER_BILINEAR)
            cr.paint()

        for idx, ann in enumerate(self.annotations):
            draw_annotation_cairo(cr, ann, selected=(idx == self.selected_idx))

        if self._active_ann is not None:
            if self._active_ann.kind in ("pixelate", "blur"):
                # Live dashed redaction box while dragging
                rx = min(self._active_ann.x1, self._active_ann.x2)
                ry = min(self._active_ann.y1, self._active_ann.y2)
                rw = abs(self._active_ann.x2 - self._active_ann.x1)
                rh = abs(self._active_ann.y2 - self._active_ann.y1)
                cr.set_source_rgba(0.0, 0.0, 0.0, 0.45)
                cr.rectangle(rx, ry, rw, rh)
                cr.fill_preserve()
                cr.set_source_rgba(1.0, 1.0, 1.0, 0.9)
                cr.set_line_width(2.0 / max(0.2, scale))
                cr.stroke()
            else:
                draw_annotation_cairo(cr, self._active_ann, selected=False)

        # Crop overlay inside image space
        if self._crop_rect is not None:
            x1, y1, x2, y2 = self._crop_rect
            rx, ry = min(x1, x2), min(y1, y2)
            rw, rh = abs(x2 - x1), abs(y2 - y1)
            cr.set_source_rgba(0.0, 0.0, 0.0, 0.55)
            cr.rectangle(0, 0, iw, ih)
            cr.rectangle(rx, ry, rw, rh)
            cr.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
            cr.fill()
            cr.set_fill_rule(cairo.FILL_RULE_WINDING)
            pr, pg, pb, _ = hex_to_rgba(f"#{self.win.scheme_colours.get('primary', 'ffffff')}")
            cr.set_source_rgba(pr, pg, pb, 0.98)
            cr.set_line_width(2.0 / max(0.2, scale))
            cr.rectangle(rx, ry, rw, rh)
            cr.stroke()

        cr.restore()

        # Subtle hairline border around un-padded screenshots so dark captures stay distinct
        if pad == 0 and stops is None:
            cr.save()
            br, bg, bb, _ = hex_to_rgba(f"#{self.win.scheme_colours.get('onSurface', 'f2e1ea')}")
            cr.set_source_rgba(br, bg, bb, 0.16)
            cr.set_line_width(1.0)
            cr.rectangle(img_x + 0.5, img_y + 0.5, max(1.0, iw * scale - 1.0), max(1.0, ih * scale - 1.0))
            cr.stroke()
            cr.restore()


class EditorWindow(Adw.ApplicationWindow):
    """Main Caelestia Screenshot Studio window."""

    def __init__(self, app: Adw.Application, image_path: Path) -> None:
        super().__init__(application=app, title="Caelestia Screenshot Studio")
        self.image_path = image_path
        self.scheme_mode, self.scheme_colours = read_scheme()
        self.theme_sync = CaelestiaThemeSync(self._on_theme_changed)

        self.set_default_size(1340, 860)
        self.add_css_class("shot-window")

        img = Image.open(image_path)
        self.canvas = ShotCanvas(img, self)
        self._tool_buttons: dict[str, Gtk.ToggleButton] = {}
        self._swatch_buttons: list[tuple[str, Gtk.ToggleButton]] = []
        self._backdrop_buttons: dict[str, Gtk.ToggleButton] = {}

        self._build_ui()
        self._bind_shortcuts()
        self.refresh_status()

    def _on_theme_changed(self, mode: str, colours: dict[str, str]) -> None:
        self.scheme_mode = mode
        self.scheme_colours = colours
        if hasattr(self, "canvas"):
            self.canvas.queue_draw()

    def _build_ui(self) -> None:
        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        self.set_content(root)

        # HeaderBar
        header = Adw.HeaderBar()
        header.add_css_class("shot-header")
        header.set_show_title(False)

        # Left pill bar: Annotation Tools
        tool_bar = Gtk.Box(spacing=2)
        tool_bar.add_css_class("shot-pill-bar")
        first_btn: Gtk.ToggleButton | None = None
        for kind, label, key in TOOLS:
            btn = Gtk.ToggleButton()
            btn.add_css_class("shot-tool")
            btn.set_child(ToolIcon(kind))
            btn.set_tooltip_text(f"{label} ({key})")
            if first_btn is not None:
                btn.set_group(first_btn)
            else:
                first_btn = btn
            if kind == self.canvas.tool:
                btn.set_active(True)
            btn.connect("toggled", self._on_tool_toggled, kind)
            self._tool_buttons[kind] = btn
            tool_bar.append(btn)
        header.pack_start(tool_bar)

        # Right side: Undo/Redo, Inspector toggle, Save, Copy, Done
        actions_box = Gtk.Box(spacing=6)

        hist_bar = Gtk.Box(spacing=2)
        hist_bar.add_css_class("shot-pill-bar")
        self.undo_btn = self._icon_btn("edit-undo-symbolic", "Undo (Ctrl+Z)", lambda *_: self.canvas.undo())
        self.redo_btn = self._icon_btn("edit-redo-symbolic", "Redo (Ctrl+Y)", lambda *_: self.canvas.redo())
        clear_btn = self._icon_btn("edit-delete-symbolic", "Clear annotations", lambda *_: self.canvas.clear_annotations())
        fit_btn = self._icon_btn("zoom-fit-best-symbolic", "Reset zoom (0)", lambda *_: self.canvas.reset_view())
        hist_bar.append(self.undo_btn)
        hist_bar.append(self.redo_btn)
        hist_bar.append(clear_btn)
        hist_bar.append(fit_btn)
        actions_box.append(hist_bar)

        self.sidebar_toggle = Gtk.ToggleButton(label="Studio")
        self.sidebar_toggle.add_css_class("shot-action")
        self.sidebar_toggle.set_active(True)
        self.sidebar_toggle.set_tooltip_text("Toggle Style & Beautify panel")
        self.sidebar_toggle.connect("toggled", lambda b: self.sidebar_rev.set_reveal_child(b.get_active()))
        actions_box.append(self.sidebar_toggle)

        save_btn = Gtk.Button(label="Save")
        save_btn.add_css_class("shot-action")
        save_btn.set_tooltip_text("Save PNG to ~/Pictures/Screenshots & Copy (Ctrl+S)")
        save_btn.connect("clicked", lambda *_: self.save_to_disk())
        actions_box.append(save_btn)

        copy_btn = Gtk.Button(label="Copy")
        copy_btn.add_css_class("shot-action")
        copy_btn.set_tooltip_text("Copy edited PNG to clipboard (Ctrl+C)")
        copy_btn.connect("clicked", lambda *_: self.copy_to_clipboard(close_after=False))
        actions_box.append(copy_btn)

        done_btn = Gtk.Button(label="Done")
        done_btn.add_css_class("shot-primary")
        done_btn.set_tooltip_text("Copy edited PNG & close (Ctrl+Enter)")
        done_btn.connect("clicked", lambda *_: self.copy_to_clipboard(close_after=True))
        actions_box.append(done_btn)

        header.pack_end(actions_box)
        root.append(header)

        # Body: Canvas + Collapsible Material 3 Inspector Sidebar
        body = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        body.set_vexpand(True)

        well = Gtk.Box()
        well.add_css_class("shot-canvas-well")
        well.set_hexpand(True)
        well.set_vexpand(True)
        well.append(self.canvas)
        body.append(well)

        self.sidebar_rev = Gtk.Revealer()
        self.sidebar_rev.set_transition_type(Gtk.RevealerTransitionType.SLIDE_LEFT)
        self.sidebar_rev.set_hexpand(False)
        self.sidebar_rev.set_reveal_child(True)
        self.sidebar_rev.set_child(self._build_sidebar())
        body.append(self.sidebar_rev)

        root.append(body)

        # Bottom status bar
        bottom = Gtk.Box(spacing=12)
        bottom.add_css_class("shot-bottom-bar")
        self.status_lbl = Gtk.Label(xalign=0.0)
        self.status_lbl.add_css_class("shot-muted")
        self.status_lbl.set_hexpand(True)
        bottom.append(self.status_lbl)

        hint_lbl = Gtk.Label(label="Scroll: Zoom · Drag: Pan · Shift: Constrain · Ctrl+Enter: Copy & Close")
        hint_lbl.add_css_class("shot-muted")
        bottom.append(hint_lbl)
        root.append(bottom)

    def _icon_btn(self, icon_name: str, tip: str, cb: Any) -> Gtk.Button:
        btn = Gtk.Button.new_from_icon_name(icon_name)
        btn.add_css_class("shot-tool")
        btn.set_tooltip_text(tip)
        btn.connect("clicked", cb)
        return btn

    def _build_sidebar(self) -> Gtk.Widget:
        scroll = Gtk.ScrolledWindow()
        scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        scroll.set_propagate_natural_width(False)
        scroll.set_min_content_width(282)
        scroll.set_max_content_width(282)
        scroll.set_size_request(282, -1)
        scroll.set_hexpand(False)
        scroll.add_css_class("shot-sidebar")

        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        box.set_hexpand(False)
        box.set_margin_top(12)
        box.set_margin_bottom(12)
        box.set_margin_start(12)
        box.set_margin_end(12)

        # 1. Crop action card (visible cleanly when Crop tool or crop rect active)
        self.crop_card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        self.crop_card.add_css_class("shot-card")
        ctitle = Gtk.Label(label="CROP SELECTION", xalign=0.0)
        ctitle.add_css_class("shot-section-title")
        self.crop_card.append(ctitle)
        self.crop_dims_lbl = Gtk.Label(label="Drag on canvas to select region", xalign=0.0)
        self.crop_dims_lbl.add_css_class("shot-muted")
        self.crop_card.append(self.crop_dims_lbl)
        crow = Gtk.Box(spacing=8)
        self.apply_crop_btn = Gtk.Button(label="Apply Crop")
        self.apply_crop_btn.add_css_class("shot-primary")
        self.apply_crop_btn.set_hexpand(True)
        self.apply_crop_btn.connect("clicked", lambda *_: self.canvas.apply_crop())
        cancel_crop_btn = Gtk.Button(label="Cancel")
        cancel_crop_btn.add_css_class("shot-action")
        cancel_crop_btn.connect("clicked", lambda *_: self.canvas.cancel_crop())
        crow.append(self.apply_crop_btn)
        crow.append(cancel_crop_btn)
        self.crop_card.append(crow)
        self.crop_card.set_visible(False)
        box.append(self.crop_card)

        # 2. Color & Stroke Card
        style_card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        style_card.add_css_class("shot-card")
        stitle = Gtk.Label(label="ANNOTATION STYLE", xalign=0.0)
        stitle.add_css_class("shot-section-title")
        style_card.append(stitle)

        swatch_grid = Gtk.Grid()
        swatch_grid.set_row_spacing(8)
        swatch_grid.set_column_spacing(10)
        swatch_grid.set_halign(Gtk.Align.CENTER)
        swatch_grid.set_margin_top(2)
        swatch_grid.set_margin_bottom(2)

        swatches: list[tuple[str, str]] = [
            (f"#{self.scheme_colours['primary'].lstrip('#')}", "Theme Accent"),
            *PALETTE_SWATCHES,
        ]
        first_sw: Gtk.ToggleButton | None = None
        for idx, (hex_col, name) in enumerate(swatches):
            sb = Gtk.ToggleButton()
            sb.add_css_class("shot-swatch")
            sb.set_size_request(28, 28)
            sb.set_hexpand(False)
            sb.set_vexpand(False)
            sb.set_halign(Gtk.Align.CENTER)
            sb.set_valign(Gtk.Align.CENTER)
            sb.set_tooltip_text(name)
            p = Gtk.CssProvider()
            p.load_from_string(f"button {{ background-color: {hex_col}; }}")
            sb.get_style_context().add_provider(p, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 1)
            if first_sw is not None:
                sb.set_group(first_sw)
            else:
                first_sw = sb
            if hex_col.lower() == self.canvas.color.lower():
                sb.set_active(True)
            sb.connect("toggled", self._on_swatch_toggled, hex_col)
            self._swatch_buttons.append((hex_col, sb))
            swatch_grid.attach(sb, idx % 5, idx // 5, 1, 1)

        # Compact circular custom color picker button (10th slot in 5x2 grid)
        self.custom_color_btn = Gtk.Button(label="+")
        self.custom_color_btn.add_css_class("shot-custom-swatch")
        self.custom_color_btn.set_size_request(28, 28)
        self.custom_color_btn.set_hexpand(False)
        self.custom_color_btn.set_vexpand(False)
        self.custom_color_btn.set_halign(Gtk.Align.CENTER)
        self.custom_color_btn.set_valign(Gtk.Align.CENTER)
        self.custom_color_btn.set_tooltip_text("Pick custom color")
        self._custom_color_css = Gtk.CssProvider()
        self.custom_color_btn.get_style_context().add_provider(
            self._custom_color_css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 1
        )
        self.custom_color_btn.connect("clicked", self._on_pick_custom_color)
        swatch_grid.attach(self.custom_color_btn, 4, 1, 1, 1)
        style_card.append(swatch_grid)

        # Stroke width slider
        w_hdr = Gtk.Box()
        w_lbl = Gtk.Label(label="Stroke Width", xalign=0.0, hexpand=True)
        w_lbl.add_css_class("shot-field-label")
        w_hdr.append(w_lbl)
        self.stroke_lbl = Gtk.Label(label="4 px")
        self.stroke_lbl.add_css_class("shot-muted")
        w_hdr.append(self.stroke_lbl)
        style_card.append(w_hdr)
        stroke_scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 1, 18, 1)
        stroke_scale.set_value(self.canvas.stroke_width)
        stroke_scale.connect("value-changed", self._on_stroke_changed)
        style_card.append(stroke_scale)

        # Font / Badge size slider
        f_hdr = Gtk.Box()
        f_lbl = Gtk.Label(label="Text & Badge Size", xalign=0.0, hexpand=True)
        f_lbl.add_css_class("shot-field-label")
        f_hdr.append(f_lbl)
        self.font_lbl = Gtk.Label(label="20 pt")
        self.font_lbl.add_css_class("shot-muted")
        f_hdr.append(self.font_lbl)
        style_card.append(f_hdr)
        font_scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 12, 48, 1)
        font_scale.set_value(self.canvas.font_size)
        font_scale.connect("value-changed", self._on_font_changed)
        style_card.append(font_scale)

        # Shape fill & Text pill toggles
        toggles_row = Gtk.Box(spacing=6)
        toggles_row.set_homogeneous(True)
        fill_btn = Gtk.ToggleButton(label="Fill Shape")
        fill_btn.add_css_class("shot-chip")
        fill_btn.set_active(self.canvas.fill_shape)
        fill_btn.connect("toggled", lambda b: setattr(self.canvas, "fill_shape", b.get_active()))
        pill_btn = Gtk.ToggleButton(label="Text Badge")
        pill_btn.add_css_class("shot-chip")
        pill_btn.set_active(self.canvas.text_pill)
        pill_btn.connect("toggled", lambda b: setattr(self.canvas, "text_pill", b.get_active()))
        toggles_row.append(fill_btn)
        toggles_row.append(pill_btn)
        style_card.append(toggles_row)
        box.append(style_card)

        # 3. Beautify & Frame Card (Padding, Corners, Drop Shadow, Gradient Backdrop)
        frame_card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        frame_card.add_css_class("shot-card")
        btitle = Gtk.Label(label="BEAUTIFY & FRAME", xalign=0.0)
        btitle.add_css_class("shot-section-title")
        frame_card.append(btitle)

        bd_grid = Gtk.Grid()
        bd_grid.set_row_spacing(6)
        bd_grid.set_column_spacing(6)
        bd_grid.set_row_homogeneous(True)
        bd_grid.set_column_homogeneous(True)
        first_bd: Gtk.ToggleButton | None = None
        for idx, (bid, blabel) in enumerate(
            (
                ("none", "None"),
                ("theme", "Theme"),
                ("midnight", "Midnight"),
                ("sunset", "Sunset"),
                ("ocean", "Ocean"),
                ("graphite", "Graphite"),
            )
        ):
            bb = Gtk.ToggleButton(label=blabel)
            bb.add_css_class("shot-chip")
            if first_bd is not None:
                bb.set_group(first_bd)
            else:
                first_bd = bb
            if bid == self.canvas.frame.backdrop:
                bb.set_active(True)
            bb.connect("toggled", self._on_backdrop_toggled, bid)
            self._backdrop_buttons[bid] = bb
            bd_grid.attach(bb, idx % 3, idx // 3, 1, 1)
        frame_card.append(bd_grid)

        p_hdr = Gtk.Box()
        p_lbl = Gtk.Label(label="Padding", xalign=0.0, hexpand=True)
        p_lbl.add_css_class("shot-field-label")
        p_hdr.append(p_lbl)
        self.pad_lbl = Gtk.Label(label="0 px")
        self.pad_lbl.add_css_class("shot-muted")
        p_hdr.append(self.pad_lbl)
        frame_card.append(p_hdr)
        self.pad_scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 72, 2)
        self.pad_scale.set_value(self.canvas.frame.padding)
        self.pad_scale.connect("value-changed", self._on_padding_changed)
        frame_card.append(self.pad_scale)

        r_hdr = Gtk.Box()
        r_lbl = Gtk.Label(label="Corner Radius", xalign=0.0, hexpand=True)
        r_lbl.add_css_class("shot-field-label")
        r_hdr.append(r_lbl)
        self.rad_lbl = Gtk.Label(label="12 px")
        self.rad_lbl.add_css_class("shot-muted")
        r_hdr.append(self.rad_lbl)
        frame_card.append(r_hdr)
        rad_scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 32, 1)
        rad_scale.set_value(self.canvas.frame.radius)
        rad_scale.connect("value-changed", self._on_radius_changed)
        frame_card.append(rad_scale)

        sh_hdr = Gtk.Box()
        sh_lbl = Gtk.Label(label="Shadow", xalign=0.0, hexpand=True)
        sh_lbl.add_css_class("shot-field-label")
        sh_hdr.append(sh_lbl)
        self.sh_lbl = Gtk.Label(label="45%")
        self.sh_lbl.add_css_class("shot-muted")
        sh_hdr.append(self.sh_lbl)
        frame_card.append(sh_hdr)
        sh_scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 100, 5)
        sh_scale.set_value(self.canvas.frame.shadow)
        sh_scale.connect("value-changed", self._on_shadow_changed)
        frame_card.append(sh_scale)

        box.append(frame_card)
        scroll.set_child(box)
        return scroll

    def _bind_shortcuts(self) -> None:
        key_ctrl = Gtk.EventControllerKey()
        key_ctrl.connect("key-pressed", self._on_key_pressed)
        key_ctrl.connect("key-released", self._on_key_released)
        self.add_controller(key_ctrl)

    def _on_key_pressed(self, _c: Gtk.EventControllerKey, keyval: int, _kc: int, state: Gdk.ModifierType) -> bool:
        if keyval in (Gdk.KEY_Shift_L, Gdk.KEY_Shift_R):
            self.canvas.shift_down = True
        if keyval == Gdk.KEY_space:
            self.canvas.space_down = True

        # Don't steal single-key shortcuts while typing inside an Entry / Popover
        focus = self.get_focus()
        if isinstance(focus, Gtk.Editable):
            return False

        ctrl = bool(state & Gdk.ModifierType.CONTROL_MASK)
        shift = bool(state & Gdk.ModifierType.SHIFT_MASK)

        if ctrl and keyval in (Gdk.KEY_Return, Gdk.KEY_KP_Enter):
            self.copy_to_clipboard(close_after=True)
            return True
        if ctrl and keyval in (Gdk.KEY_z, Gdk.KEY_Z):
            if shift:
                self.canvas.redo()
            else:
                self.canvas.undo()
            return True
        if ctrl and keyval in (Gdk.KEY_y, Gdk.KEY_Y):
            self.canvas.redo()
            return True
        if ctrl and keyval in (Gdk.KEY_c, Gdk.KEY_C):
            self.copy_to_clipboard(close_after=False)
            return True
        if ctrl and keyval in (Gdk.KEY_s, Gdk.KEY_S):
            self.save_to_disk()
            return True
        if keyval in (Gdk.KEY_Return, Gdk.KEY_KP_Enter) and self.canvas._crop_rect is not None:
            self.canvas.apply_crop()
            return True
        if keyval == Gdk.KEY_Escape:
            if self.canvas._crop_rect is not None:
                self.canvas.cancel_crop()
            else:
                self.close()
            return True
        if keyval in (Gdk.KEY_Delete, Gdk.KEY_BackSpace):
            return self.canvas.delete_selected()
        if keyval == Gdk.KEY_0:
            self.canvas.reset_view()
            return True

        if not ctrl:
            ch = Gdk.keyval_to_unicode(keyval)
            if ch:
                low = chr(ch).lower()
                for kind, _lbl, shortcut in TOOLS:
                    if low == shortcut.lower():
                        self.select_tool(kind)
                        return True
        return False

    def _on_key_released(self, _c: Gtk.EventControllerKey, keyval: int, _kc: int, _state: Gdk.ModifierType) -> None:
        if keyval in (Gdk.KEY_Shift_L, Gdk.KEY_Shift_R):
            self.canvas.shift_down = False
        if keyval == Gdk.KEY_space:
            self.canvas.space_down = False

    def select_tool(self, kind: str) -> None:
        if kind in self._tool_buttons:
            self._tool_buttons[kind].set_active(True)

    def _on_tool_toggled(self, btn: Gtk.ToggleButton, kind: str) -> None:
        if not btn.get_active():
            return
        self.canvas.tool = kind
        if kind != "select":
            self.canvas.selected_idx = -1
        if kind != "crop":
            self.canvas._crop_rect = None
        self.canvas.queue_draw()
        self.refresh_status()

    def _on_swatch_toggled(self, btn: Gtk.ToggleButton, hex_col: str) -> None:
        if btn.get_active():
            self.canvas.color = hex_col

    def _on_pick_custom_color(self, _btn: Gtk.Button) -> None:
        dialog = Gtk.ColorDialog()
        rgba = Gdk.RGBA()
        rgba.parse(self.canvas.color)

        def _done(dlg: Gtk.ColorDialog, res: Gio.AsyncResult) -> None:
            try:
                picked = dlg.choose_rgba_finish(res)
            except GLib.Error:
                return
            r = max(0, min(255, round(picked.red * 255)))
            g = max(0, min(255, round(picked.green * 255)))
            b = max(0, min(255, round(picked.blue * 255)))
            hex_col = f"#{r:02x}{g:02x}{b:02x}"
            self.canvas.color = hex_col
            luma = 0.299 * r + 0.587 * g + 0.114 * b
            fg = "#111111" if luma > 155 else "#ffffff"
            self._custom_color_css.load_from_string(
                f"button {{ background-color: {hex_col}; color: {fg}; border-style: solid; }}"
            )

        dialog.choose_rgba(self, rgba, None, _done)

    def _on_stroke_changed(self, scale: Gtk.Scale) -> None:
        val = scale.get_value()
        self.canvas.stroke_width = val
        self.stroke_lbl.set_label(f"{int(round(val))} px")

    def _on_font_changed(self, scale: Gtk.Scale) -> None:
        val = scale.get_value()
        self.canvas.font_size = val
        self.font_lbl.set_label(f"{int(round(val))} pt")

    def _on_backdrop_toggled(self, btn: Gtk.ToggleButton, bid: str) -> None:
        if not btn.get_active():
            return
        self.canvas.frame.backdrop = bid
        if bid != "none" and self.canvas.frame.padding == 0:
            self.pad_scale.set_value(32)
        self.canvas.queue_draw()
        self.refresh_status()

    def _on_padding_changed(self, scale: Gtk.Scale) -> None:
        val = int(round(scale.get_value()))
        self.canvas.frame.padding = val
        self.pad_lbl.set_label(f"{val} px")
        self.canvas.queue_draw()
        self.refresh_status()

    def _on_radius_changed(self, scale: Gtk.Scale) -> None:
        val = int(round(scale.get_value()))
        self.canvas.frame.radius = val
        self.rad_lbl.set_label(f"{val} px")
        self.canvas.queue_draw()

    def _on_shadow_changed(self, scale: Gtk.Scale) -> None:
        val = int(round(scale.get_value()))
        self.canvas.frame.shadow = val
        self.sh_lbl.set_label(f"{val}%")
        self.canvas.queue_draw()

    def open_text_popover(self, sx: float, sy: float, ix: float, iy: float) -> None:
        pop = Gtk.Popover()
        pop.set_parent(self.canvas)
        rect = Gdk.Rectangle()
        rect.x, rect.y, rect.width, rect.height = int(round(sx)), int(round(sy)), 1, 1
        pop.set_pointing_to(rect)

        row = Gtk.Box(spacing=6)
        row.set_margin_top(4)
        row.set_margin_bottom(4)
        row.set_margin_start(4)
        row.set_margin_end(4)

        entry = Gtk.Entry(placeholder_text="Type label & press Enter")
        entry.set_width_chars(24)
        add_btn = Gtk.Button(label="Add")
        add_btn.add_css_class("shot-primary")

        def _commit(*_args: object) -> None:
            txt = entry.get_text().strip()
            if txt:
                self.canvas._push_undo()
                self.canvas.annotations.append(
                    Annotation(
                        kind="text",
                        color=self.canvas.color,
                        font_size=self.canvas.font_size,
                        text_pill=self.canvas.text_pill,
                        x1=ix,
                        y1=iy,
                        text=txt,
                    )
                )
                self.canvas.queue_draw()
                self.refresh_status()
            pop.popdown()

        entry.connect("activate", _commit)
        add_btn.connect("clicked", _commit)
        row.append(entry)
        row.append(add_btn)
        pop.set_child(row)
        pop.popup()
        entry.grab_focus()

    def refresh_status(self) -> None:
        iw, ih = self.canvas.base_img.size
        pad = self.canvas.frame.padding if (self.canvas.frame.padding > 0 or self.canvas.frame.backdrop != "none") else 0
        out_w, out_h = iw + pad * 2, ih + pad * 2
        zoom_pct = int(round(self.canvas.user_zoom * 100))
        self.status_lbl.set_label(
            f"{out_w} × {out_h} px  ·  Zoom {zoom_pct}%  ·  {len(self.canvas.annotations)} annotation(s)"
        )
        self.undo_btn.set_sensitive(len(self.canvas._undo_stack) > 0)
        self.redo_btn.set_sensitive(len(self.canvas._redo_stack) > 0)

        crop_active = self.canvas.tool == "crop" or self.canvas._crop_rect is not None
        self.crop_card.set_visible(crop_active)
        if self.canvas._crop_rect is not None:
            x1, y1, x2, y2 = self.canvas._crop_rect
            cw, ch = int(round(abs(x2 - x1))), int(round(abs(y2 - y1)))
            self.crop_dims_lbl.set_label(f"Selected: {cw} × {ch} px (press Enter to apply)")
            self.apply_crop_btn.set_sensitive(cw >= 12 and ch >= 12)
        else:
            self.crop_dims_lbl.set_label("Drag on canvas to select region")
            self.apply_crop_btn.set_sensitive(False)

    def _render_png_bytes(self) -> bytes:
        final_img = compose_final_image(
            self.canvas.base_img,
            self.canvas.annotations,
            self.canvas.frame,
            self.scheme_colours,
        )
        buf = io.BytesIO()
        final_img.save(buf, format="PNG")
        return buf.getvalue()

    def copy_to_clipboard(self, *, close_after: bool) -> None:
        png_data = self._render_png_bytes()
        subprocess.run(["wl-copy", "--type", "image/png"], input=png_data, check=False)
        try:
            LAST_SHOT_PATH.parent.mkdir(parents=True, exist_ok=True)
            LAST_SHOT_PATH.write_bytes(png_data)
        except OSError:
            pass
        subprocess.Popen(
            ["caelestia", "shell", "toaster", "info", "Screenshot", "Edited image copied", "content_copy"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
        if close_after:
            self.close()

    def save_to_disk(self) -> None:
        png_data = self._render_png_bytes()
        SCREENSHOTS_DIR.mkdir(parents=True, exist_ok=True)
        fname = datetime.datetime.now().strftime("screenshot-%Y%m%d-%H%M%S.png")
        dest = SCREENSHOTS_DIR / fname
        dest.write_bytes(png_data)
        subprocess.run(["wl-copy", "--type", "image/png"], input=png_data, check=False)
        subprocess.Popen(
            ["caelestia", "shell", "toaster", "success", "Screenshot saved", fname, "save"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )


class ShotEditorApp(Adw.Application):
    def __init__(self, image_path: Path) -> None:
        super().__init__(
            application_id="org.caelestia.ScreenshotStudio",
            flags=Gio.ApplicationFlags.NON_UNIQUE,
        )
        self._image_path = image_path

    def do_activate(self) -> None:
        win = EditorWindow(self, self._image_path)
        win.present()


def main(argv: list[str] | None = None) -> int:
    args = sys.argv[1:] if argv is None else argv
    target = Path(args[0]).expanduser() if args else LAST_SHOT_PATH
    if not target.is_file():
        print(f"Screenshot file not found: {target}", file=sys.stderr)
        return 1
    app = ShotEditorApp(target)
    return app.run([])
