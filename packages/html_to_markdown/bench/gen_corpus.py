#!/usr/bin/env python3
"""Generate same-size families of original documentation pages."""

from pathlib import Path
import sys


def write_page(path: Path, title: str, sections: list[str]) -> None:
    text = (
        '<!doctype html><html lang="en"><head><title>'
        + title
        + "</title></head><body><main><h1>"
        + title
        + "</h1>\n"
        + "\n".join(sections)
        + "\n</main></body></html>\n"
    )
    path.write_text(text, encoding="utf-8")


def prose_section(number: int) -> str:
    return f"""<section>
<h2>Equipment inspection {number}</h2>
<p>Check the application status before starting the scheduled inspection. The status page shows sensor activity
and the latest reading for each enclosure. Open the service panel when the indicator is steady.</p>
<p>Record the temperature in the inspection log. Confirm the reading with a second measurement after the enclosure
has cooled. Contact the site supervisor if the readings differ.</p>
<blockquote><p>Use a calibrated thermometer for each measurement.</p></blockquote>
</section>"""


def mixed_section(number: int) -> str:
    return f"""<section>
<h2>Sampling procedure {number}</h2>
<p>Use a <strong>fresh container</strong> for each sample and keep the
<em>original label</em> until the review is complete. Record the mass using <code>scale read</code>.</p>
<ul><li>Check the balance</li><li>Log the location</li><li>Store the sample</li></ul>
<ol><li>Read the instructions</li><li>Record the observations</li></ol>
<blockquote><p>Keep the lid closed during transport.</p></blockquote>
<pre><code>  scale read
  sample log
</code></pre>
</section>"""


def main() -> None:
    destination = Path(sys.argv[1])
    write_page(destination / "prose.html", "Maintenance field guide", [prose_section(i) for i in range(350)])
    write_page(destination / "mixed.html", "Sample collection handbook", [mixed_section(i) for i in range(350)])


if __name__ == "__main__":
    main()
