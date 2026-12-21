"""Vector annotation model + full-resolution Pillow/Cairo renderer."""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Any

import cairo
import gi

gi.require_version("Pango", "1.0")
gi.require_version("PangoCairo", "1.0")
from gi.repository import Pango, PangoCairo
from PIL import Image, ImageDraw, ImageFilter


@dataclass
class FrameSettings:
    """Beautify backdrop, outer padding, rounded corners, and shadow."""

    padding: int = 0
    radius: int = 12
    shadow: int = 45
    backdrop: str = "none"  # none | theme | midnight | sunset | ocean | graphite


@dataclass
class Annotation:
    """Single vector or redaction annotation stored in base image pixel space."""

    kind: str  # pen | highlight | line | arrow | rect | ellipse | text | step | pixelate | blur
    color: str = "#ff5252"
    stroke_width: float = 4.0
    filled: bool = False
    opacity: float = 1.0
    points: list[tuple[float, float]] = field(default_factory=list)
    x1: float = 0.0
    y1: float = 0.0
    x2: float = 0.0
    y2: float = 0.0
    text: str = ""
    font_size: float = 20.0
    text_pill: bool = True
    step_num: int = 1

    def clone(self) -> Annotation:
        return Annotation(
            kind=self.kind,
            color=self.color,
            stroke_width=self.stroke_width,
            filled=self.filled,
            opacity=self.opacity,
            points=list(self.points),
            x1=self.x1,
            y1=self.y1,
            x2=self.x2,
            y2=self.y2,
            text=self.text,
            font_size=self.font_size,
            text_pill=self.text_pill,
            step_num=self.step_num,
        )

    def translate(self, dx: float, dy: float) -> None:
        self.x1 += dx
        self.y1 += dy
        self.x2 += dx
        self.y2 += dy
        if self.points:
            self.points = [(px + dx, py + dy) for px, py in self.points]

    def bounds(self) -> tuple[float, float, float, float]:
        if self.kind in ("pen", "highlight") and self.points:
            xs = [p[0] for p in self.points]
            ys = [p[1] for p in self.points]
            pad = max(8.0, self.stroke_width)
            return min(xs) - pad, min(ys) - pad, max(xs) + pad, max(ys) + pad
        if self.kind == "step":
            r = max(14.0, self.font_size * 0.72) + 4.0
            return self.x1 - r, self.y1 - r, self.x1 + r, self.y1 + r
        if self.kind == "text":
            est_w = max(48.0, len(self.text) * self.font_size * 0.62 + 24.0)
            est_h = self.font_size * 1.65 + 12.0
            return self.x1 - 6.0, self.y1 - 6.0, self.x1 + est_w, self.y1 + est_h
        pad = max(8.0, self.stroke_width)
        return (
            min(self.x1, self.x2) - pad,
            min(self.y1, self.y2) - pad,
            max(self.x1, self.x2) + pad,
            max(self.y1, self.y2) + pad,
        )

    def hit_test(self, px: float, py: float) -> bool:
        bx1, by1, bx2, by2 = self.bounds()
        return bx1 <= px <= bx2 and by1 <= py <= by2


def hex_to_rgba(hex_str: str, alpha: float = 1.0) -> tuple[float, float, float, float]:
    s = hex_str.strip().lstrip("#")
    if len(s) != 6:
        return (1.0, 0.32, 0.32, alpha)
    return (int(s[0:2], 16) / 255.0, int(s[2:4], 16) / 255.0, int(s[4:6], 16) / 255.0, alpha)


def contrast_text_for_hex(hex_str: str) -> tuple[float, float, float]:
    r, g, b, _ = hex_to_rgba(hex_str, 1.0)
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    return (0.08, 0.08, 0.09) if lum > 0.62 else (0.98, 0.98, 0.99)


def _rounded_rect_path(cr: cairo.Context, x: float, y: float, w: float, h: float, r: float) -> None:
    r = max(0.0, min(r, abs(w) / 2.0, abs(h) / 2.0))
    cr.new_sub_path()
    cr.arc(x + w - r, y + r, r, -math.pi / 2.0, 0.0)
    cr.arc(x + w - r, y + h - r, r, 0.0, math.pi / 2.0)
    cr.arc(x + r, y + h - r, r, math.pi / 2.0, math.pi)
    cr.arc(x + r, y + r, r, math.pi, 3.0 * math.pi / 2.0)
    cr.close_path()


def apply_redaction_to_pil(img: Image.Image, ann: Annotation) -> Image.Image:
    """Apply irreversible pixelation or Gaussian blur inside rect bounds."""
    w, h = img.size
    x1 = max(0, min(w, int(round(min(ann.x1, ann.x2)))))
    y1 = max(0, min(h, int(round(min(ann.y1, ann.y2)))))
    x2 = max(0, min(w, int(round(max(ann.x1, ann.x2)))))
    y2 = max(0, min(h, int(round(max(ann.y1, ann.y2)))))
    if x2 - x1 < 4 or y2 - y1 < 4:
        return img
    region = img.crop((x1, y1, x2, y2))
    if ann.kind == "pixelate":
        block = max(8, int(round(ann.stroke_width * 2.5)))
        sw = max(1, (x2 - x1) // block)
        sh = max(1, (y2 - y1) // block)
        edited = region.resize((sw, sh), Image.Resampling.NEAREST).resize(
            (x2 - x1, y2 - y1), Image.Resampling.NEAREST
        )
    else:
        radius = max(6, int(round(ann.stroke_width * 2.2)))
        edited = region.filter(ImageFilter.GaussianBlur(radius=radius))
    out = img.copy()
    out.paste(edited, (x1, y1))
    return out


def draw_annotation_cairo(cr: cairo.Context, ann: Annotation, selected: bool = False) -> None:
    """Render a vector annotation onto a Cairo surface in image coordinate space."""
    cr.save()
    r, g, b, a = hex_to_rgba(ann.color, ann.opacity)

    if ann.kind in ("pen", "highlight") and len(ann.points) >= 1:
        alpha = 0.40 if ann.kind == "highlight" else ann.opacity
        width = ann.stroke_width * (3.2 if ann.kind == "highlight" else 1.0)
        cr.set_source_rgba(r, g, b, alpha)
        cr.set_line_width(width)
        cr.set_line_cap(cairo.LINE_CAP_ROUND)
        cr.set_line_join(cairo.LINE_JOIN_ROUND)
        cr.move_to(*ann.points[0])
        if len(ann.points) == 1:
            cr.line_to(ann.points[0][0] + 0.1, ann.points[0][1] + 0.1)
        else:
            for pt in ann.points[1:]:
                cr.line_to(*pt)
        cr.stroke()

    elif ann.kind in ("line", "arrow"):
        cr.set_source_rgba(r, g, b, a)
        cr.set_line_width(ann.stroke_width)
        cr.set_line_cap(cairo.LINE_CAP_ROUND)
        cr.move_to(ann.x1, ann.y1)
        cr.line_to(ann.x2, ann.y2)
        cr.stroke()
        if ann.kind == "arrow":
            dx = ann.x2 - ann.x1
            dy = ann.y2 - ann.y1
            dist = math.hypot(dx, dy)
            if dist > 4.0:
                ang = math.atan2(dy, dx)
                head_len = max(14.0, ann.stroke_width * 3.8)
                spread = math.pi / 6.5
                p1x = ann.x2 - head_len * math.cos(ang - spread)
                p1y = ann.y2 - head_len * math.sin(ang - spread)
                p2x = ann.x2 - head_len * math.cos(ang + spread)
                p2y = ann.y2 - head_len * math.sin(ang + spread)
                cr.move_to(ann.x2, ann.y2)
                cr.line_to(p1x, p1y)
                cr.line_to(p2x, p2y)
                cr.close_path()
                cr.fill()

    elif ann.kind == "rect":
        rx, ry = min(ann.x1, ann.x2), min(ann.y1, ann.y2)
        rw, rh = abs(ann.x2 - ann.x1), abs(ann.y2 - ann.y1)
        _rounded_rect_path(cr, rx, ry, rw, rh, min(8.0, rw * 0.15, rh * 0.15))
        if ann.filled:
            cr.set_source_rgba(r, g, b, 0.25)
            cr.fill_preserve()
        cr.set_source_rgba(r, g, b, a)
        cr.set_line_width(ann.stroke_width)
        cr.stroke()

    elif ann.kind == "ellipse":
        cx = (ann.x1 + ann.x2) / 2.0
        cy = (ann.y1 + ann.y2) / 2.0
        rx = max(1.0, abs(ann.x2 - ann.x1) / 2.0)
        ry = max(1.0, abs(ann.y2 - ann.y1) / 2.0)
        cr.save()
        cr.translate(cx, cy)
        cr.scale(rx, ry)
        cr.arc(0.0, 0.0, 1.0, 0.0, 2.0 * math.pi)
        cr.restore()
        if ann.filled:
            cr.set_source_rgba(r, g, b, 0.25)
            cr.fill_preserve()
        cr.set_source_rgba(r, g, b, a)
        cr.set_line_width(ann.stroke_width)
        cr.stroke()

    elif ann.kind == "step":
        radius = max(14.0, ann.font_size * 0.72)
        # Subtle shadow
        cr.set_source_rgba(0.0, 0.0, 0.0, 0.35)
        cr.arc(ann.x1, ann.y1 + 2.0, radius, 0.0, 2.0 * math.pi)
        cr.fill()
        # Circle badge
        cr.set_source_rgba(r, g, b, 1.0)
        cr.arc(ann.x1, ann.y1, radius, 0.0, 2.0 * math.pi)
        cr.fill()
        cr.set_source_rgba(1.0, 1.0, 1.0, 0.9)
        cr.set_line_width(2.0)
        cr.arc(ann.x1, ann.y1, radius, 0.0, 2.0 * math.pi)
        cr.stroke()
        layout = PangoCairo.create_layout(cr)
        desc = Pango.FontDescription(f"Google Sans Flex Bold {int(round(radius * 0.85))}")
        layout.set_font_description(desc)
        layout.set_text(str(ann.step_num), -1)
        tw, th = layout.get_pixel_size()
        tr, tg, tb = contrast_text_for_hex(ann.color)
        cr.set_source_rgb(tr, tg, tb)
        cr.move_to(ann.x1 - tw / 2.0, ann.y1 - th / 2.0)
        PangoCairo.show_layout(cr, layout)

    elif ann.kind == "text" and ann.text:
        layout = PangoCairo.create_layout(cr)
        desc = Pango.FontDescription(f"Google Sans Flex SemiBold {max(10, int(round(ann.font_size)))}")
        layout.set_font_description(desc)
        layout.set_text(ann.text, -1)
        tw, th = layout.get_pixel_size()
        if ann.text_pill:
            pad_x, pad_y = 10.0, 5.0
            _rounded_rect_path(cr, ann.x1 - pad_x, ann.y1 - pad_y, tw + pad_x * 2, th + pad_y * 2, 10.0)
            cr.set_source_rgba(r, g, b, 0.94)
            cr.fill()
            tr, tg, tb = contrast_text_for_hex(ann.color)
            cr.set_source_rgb(tr, tg, tb)
        else:
            cr.set_source_rgba(0.0, 0.0, 0.0, 0.55)
            cr.move_to(ann.x1 + 1.5, ann.y1 + 1.5)
            PangoCairo.show_layout(cr, layout)
            cr.set_source_rgba(r, g, b, 1.0)
        cr.move_to(ann.x1, ann.y1)
        PangoCairo.show_layout(cr, layout)

    elif ann.kind in ("pixelate", "blur"):
        # Outline only on live preview if selected (actual pixels handled on composite)
        if selected:
            rx, ry = min(ann.x1, ann.x2), min(ann.y1, ann.y2)
            rw, rh = abs(ann.x2 - ann.x1), abs(ann.y2 - ann.y1)
            cr.set_source_rgba(r, g, b, 0.85)
            cr.set_line_width(2.0)
            cr.set_dash([5.0, 4.0])
            cr.rectangle(rx, ry, rw, rh)
            cr.stroke()

    if selected:
        bx1, by1, bx2, by2 = ann.bounds()
        cr.set_source_rgba(1.0, 1.0, 1.0, 0.9)
        cr.set_line_width(1.5)
        cr.set_dash([5.0, 4.0])
        cr.rectangle(bx1, by1, bx2 - bx1, by2 - by1)
        cr.stroke()

    cr.restore()


BACKDROP_PRESETS: dict[str, tuple[str, str]] = {
    "midnight": ("#141b2d", "#2c1e3e"),
    "sunset": ("#4c1d3d", "#b84a39"),
    "ocean": ("#0f3443", "#347b75"),
    "graphite": ("#1e2124", "#32373d"),
}


def backdrop_stops(style: str, scheme_colours: dict[str, str]) -> tuple[str, str] | None:
    if style == "none":
        return None
    if style == "theme":
        c1 = f"#{scheme_colours.get('primaryContainer', '3a2e4c').lstrip('#')}"
        c2 = f"#{scheme_colours.get('tertiaryContainer', '4e3531').lstrip('#')}"
        return (c1, c2)
    return BACKDROP_PRESETS.get(style, ("#1e2124", "#32373d"))


def _pillow_gradient(w: int, h: int, c1_hex: str, c2_hex: str) -> Image.Image:
    r1, g1, b1, _ = hex_to_rgba(c1_hex)
    r2, g2, b2, _ = hex_to_rgba(c2_hex)
    grad = Image.new("RGBA", (2, 2))
    grad.putpixel((0, 0), (round(r1 * 255), round(g1 * 255), round(b1 * 255), 255))
    grad.putpixel((1, 0), (round((r1 + r2) * 127.5), round((g1 + g2) * 127.5), round((b1 + b2) * 127.5), 255))
    grad.putpixel((0, 1), (round((r1 + r2) * 127.5), round((g1 + g2) * 127.5), round((b1 + b2) * 127.5), 255))
    grad.putpixel((1, 1), (round(r2 * 255), round(g2 * 255), round(b2 * 255), 255))
    return grad.resize((w, h), Image.Resampling.BILINEAR)


def _rounded_mask(w: int, h: int, radius: int) -> Image.Image:
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    if radius <= 0:
        draw.rectangle((0, 0, w - 1, h - 1), fill=255)
    else:
        draw.rounded_rectangle((0, 0, w - 1, h - 1), radius=radius, fill=255)
    return mask


def render_annotated_base(base_img: Image.Image, annotations: list[Annotation]) -> Image.Image:
    """Render redactions + vector annotations onto a copy of base_img."""
    work = base_img.convert("RGBA")
    for ann in annotations:
        if ann.kind in ("pixelate", "blur"):
            work = apply_redaction_to_pil(work, ann)

    # Pillow RGBA -> Cairo ARGB32 (BGRA little-endian)
    raw = work.tobytes("raw", "BGRA")
    w, h = work.size
    surface = cairo.ImageSurface.create_for_data(bytearray(raw), cairo.FORMAT_ARGB32, w, h)
    cr = cairo.Context(surface)
    for ann in annotations:
        if ann.kind not in ("pixelate", "blur"):
            draw_annotation_cairo(cr, ann, selected=False)
    surface.flush()
    return Image.frombuffer("RGBA", (w, h), bytes(surface.get_data()), "raw", "BGRA", 0, 1).copy()


def compose_final_image(
    base_img: Image.Image,
    annotations: list[Annotation],
    frame: FrameSettings,
    scheme_colours: dict[str, str],
) -> Image.Image:
    """Composite annotated screenshot with optional Beautify padding, corners, shadow & gradient."""
    annotated = render_annotated_base(base_img, annotations)
    w, h = annotated.size
    stops = backdrop_stops(frame.backdrop, scheme_colours)
    pad = max(0, int(frame.padding))
    rad = max(0, int(frame.radius)) if (pad > 0 or stops is not None) else 0

    if pad == 0 and stops is None:
        return annotated

    if rad > 0:
        mask = _rounded_mask(w, h, rad)
        clipped = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        clipped.paste(annotated, (0, 0), mask)
    else:
        clipped = annotated

    out_w = w + pad * 2
    out_h = h + pad * 2
    if stops is not None:
        canvas = _pillow_gradient(out_w, out_h, stops[0], stops[1])
    else:
        canvas = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))

    if frame.shadow > 0 and pad >= 4:
        alpha_val = max(30, min(210, round(frame.shadow * 1.9)))
        blur_rad = max(6, min(pad, round(frame.shadow * 0.42)))
        y_off = max(2, blur_rad // 3)
        shadow_layer = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))
        sdraw = ImageDraw.Draw(shadow_layer)
        if rad > 0:
            sdraw.rounded_rectangle(
                (pad, pad + y_off, pad + w - 1, pad + y_off + h - 1),
                radius=rad,
                fill=(0, 0, 0, alpha_val),
            )
        else:
            sdraw.rectangle((pad, pad + y_off, pad + w - 1, pad + y_off + h - 1), fill=(0, 0, 0, alpha_val))
        shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(radius=blur_rad))
        canvas = Image.alpha_composite(canvas, shadow_layer)

    canvas.paste(clipped, (pad, pad), clipped)
    return canvas
