"""Image previews through `kitten icat`, which comes with kitty.

Ranger's own kitty method needs Pillow; this needs nothing but kitty.
"""

import os
import shutil
import subprocess

from ranger.ext.img_display import ImageDisplayer, register_image_displayer


def icat(*args):
    command = ["kitten" if shutil.which("kitten") else "kitty"]
    if command == ["kitty"]:
        command.append("+kitten")
    subprocess.run(
        command + ["icat", "--stdin=no", "--transfer-mode=stream", *args],
        check=False,
        stderr=subprocess.DEVNULL,
    )


@register_image_displayer("icat")
class Icat(ImageDisplayer):
    def draw(self, path, start_x, start_y, width, height):
        icat("--clear", "--place", f"{width}x{height}@{start_x}x{start_y}", path)

    def clear(self, start_x, start_y, width, height):
        icat("--clear")

    def quit(self):
        icat("--clear")


def _enable_in_kitty():
    import ranger.api

    previous = ranger.api.hook_init

    def hook_init(fm):
        previous(fm)
        fm.settings.preview_images = os.environ.get("TERM") == "xterm-kitty"

    ranger.api.hook_init = hook_init


_enable_in_kitty()
