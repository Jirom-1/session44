#!/usr/bin/env python3
"""Generate a QR code (PNG or SVG) for a URL.

Setup (once):
    pip install "qrcode[pil]"

Examples:
    python make_qr.py https://files.jisinmi.com/press-kit.pdf
    python make_qr.py https://files.jisinmi.com/press-kit.pdf -o poster-qr.png --box-size 30
    python make_qr.py https://files.jisinmi.com/press-kit.pdf -o flyer-qr.svg
    python make_qr.py https://jisinmi.com --fg "#1a1a1a" --bg "#f5f1e8"
"""

import argparse
import sys
from pathlib import Path

try:
    import qrcode
    from qrcode.constants import ERROR_CORRECT_H
except ImportError:
    sys.exit('Missing dependency. Install it with:  pip install "qrcode[pil]"')


def build_qr(url: str, box_size: int, border: int) -> qrcode.QRCode:
    qr = qrcode.QRCode(
        version=None,                   # pick the smallest size that fits the URL
        error_correction=ERROR_CORRECT_H,  # ~30% damage tolerance, best for print
        box_size=box_size,
        border=border,
    )
    qr.add_data(url)
    qr.make(fit=True)
    return qr


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate a QR code for a URL.")
    parser.add_argument("url", help="Link the QR code should open")
    parser.add_argument("-o", "--output", default="qr-code.png",
                        help="Output file; .png or .svg (default: qr-code.png)")
    parser.add_argument("--box-size", type=int, default=20,
                        help="Pixels per QR square for PNG (default: 20)")
    parser.add_argument("--border", type=int, default=4,
                        help="White border in squares; keep 4+ for reliable scanning (default: 4)")
    parser.add_argument("--fg", default="black", help="Code colour (default: black)")
    parser.add_argument("--bg", default="white", help="Background colour (default: white)")
    args = parser.parse_args()

    if not args.url.startswith(("http://", "https://")):
        sys.exit("URL should start with https:// so phones open it as a link.")
    if args.border < 4:
        print("Warning: borders under 4 can make the code harder to scan.", file=sys.stderr)

    out = Path(args.output)
    qr = build_qr(args.url, args.box_size, args.border)

    if out.suffix.lower() == ".svg":
        from qrcode.image.svg import SvgPathImage
        img = qr.make_image(image_factory=SvgPathImage)
        img.save(out)
        if (args.fg, args.bg) != ("black", "white"):
            print("Note: custom colours apply to PNG only; SVG is black on white.", file=sys.stderr)
    else:
        img = qr.make_image(fill_color=args.fg, back_color=args.bg)
        img.save(out)
        width = img.size[0] if hasattr(img, "size") else img.pixel_size
        print(f"Image size: {width}x{width}px")

    print(f"Saved {out.resolve()}")
    print(f"Points to: {args.url}")
    print("Scan it with a phone before printing.")


if __name__ == "__main__":
    main()