"""Generate the paired JPEG 2000 workloads in the current directory (Pillow 13)."""

from math import sin
from random import Random

from PIL import Image


def main():
    rng = Random(42)
    width, height = 2048, 1536
    horizontal = [int(55 * sin(x / 48)) for x in range(width)]
    vertical = [int(55 * sin(y / 41)) for y in range(height)]
    diagonal = [int(55 * sin(i / 51)) for i in range(width + height)]
    pixels = bytearray()
    for y, b in enumerate(vertical):
        for x, a in enumerate(horizontal):
            c = diagonal[x + y]
            pixels.extend((
                128 + a + b + rng.randrange(-12, 13),
                128 + b + c + rng.randrange(-12, 13),
                128 + c + a + rng.randrange(-12, 13),
            ))
    image = Image.frombytes("RGB", (width, height), bytes(pixels))
    image.save("lossless.j2k", irreversible=False)
    image.save("lossy.j2k", irreversible=True, quality_mode="rates", quality_layers=[20])


if __name__ == "__main__":
    main()
