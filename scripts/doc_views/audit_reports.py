"""Render summaries of the historical audit reports from the pinned snapshot."""

from collections import Counter
from hashlib import sha256
import re

from doc_lib.markdown import generation_markers
from doc_lib.schema import DocError, json_text, key_order, object_fields, read_json, schema_version


SOURCE_COMMIT = "8bcc1542de1d596eb613f1315722947586a76b39"
SOURCE_URL = f"https://github.com/AFK-surf/pion-packages/blob/{SOURCE_COMMIT}"
REV = re.compile(r"[0-9a-f]{7,40}")
BLOB = re.compile(r"[0-9a-f]{40}")
FINDING_ID = re.compile(r"[A-Za-z0-9]+(?:[-._][A-Za-z0-9]+)*")
SEVERITIES = {"p0", "p1", "p2", "p3", "p4", "critical", "high", "medium", "low", "info", None}
STATUSES = {"open", "fixed", "informational", "unspecified"}
REVIEW_CONCLUSIONS = {"signed-off", "not-signed-off", "reviewed", "verified"}

# Canonical JSON fingerprints of the curated metadata for each source report.
# Keep these independent of the data files so validation works in shallow checkouts.
SNAPSHOT = {
    "asn1/audit/REDTEAM_REPORT.md": "cf03dd72a7977ac9320ca6fde3100ffdd806482b3a169f72eb32e9aaaaf53f48",
    "avro/audit/REPORT.md": "495a0f3ab5d5f7018ab240df69f6f74c44e3f4a5e214e7b7987c3c09128c5333",
    "brotli/audit/REPORT.md": "d0075eb9a8d0ad17a0296503ff7fc0235643bc0bd2eef9451a5f3cccbaaac08e",
    "bson/audit/REPORT.md": "82a5429931dd25ae19f693fe2fdd819f7f85336ec30c9930aa0abbbfbb773bfe",
    "cbor/audit/REPORT.md": "1e1f561c2f5a5e8aa0f61d58735a78e966f0a6e1b3d277837630ebd5ead3e37d",
    "cel/audit/REPORT.md": "6a33c7c04e35df8f8f0c6ccc75bc37e7882a301e33c810cb68f08a4e7d8c9d0e",
    "cli/audit/REPORT.md": "8921e840a21a21de68b99256ad523915beb6a560b947d87be9b669de0df906c1",
    "cookie/audit/REPORT.md": "4790fe8f6e446809c29eace09542a79f14df35f656312feb50ee476e4fd802cc",
    "crdt/audit/REPORT.md": "cab46049274bc2afd8a082f9a2d505aae230294ddce363ad1c194dd13acfa901",
    "cron/audit/REPORT.md": "b7e20947467f3c7b04636a7f9c8d097383b104edf2e2fe3afb5f578cb9d5fba4",
    "crypto/audit/REDTEAM_AUDIT.md": "b6f422976bb5b38dd7afced06ae05dc50fdf2b06f8c5b398b49ca7f4a974fa4d",
    "crypto/audit_v030/REPORT.md": "db52faba012caafd891b899b54278c2fabdbe0c2ed98457563f397a20ebec343",
    "crypto/audit_v040/REPORT.md": "452d5201994559e7908e4ee12bb96ff5722953635fb6c4e4a96387bf603c69e3",
    "csp/audit/README.md": "54886f5bdb590661af77a6b21ec57816c6e4a2cd14502b1a076c2a5c4c2b3bda",
    "css/audit/REPORT.md": "6fee9bccf0f0fa9f34899e31860d3a9954ba5341068cd00060c51b265f24ff78",
    "css_color/audit/REPORT.md": "19ef7038d9f12d8f3fc9d4dd9bac64f4f17fff74ae7d89f81dd0682cbc59416e",
    "csv/audit/REPORT.md": "c74581587a016f61bd9857ecdc33f2e8d2757fc5d55324ff1aaf86639a17c017",
    "dash/audit/REPORT.md": "f7b0de12f4fce13fa75695b5725c6987c0438f9da3188d8088453a21b0813d80",
    "decimal/audit/REPORT.md": "aad16c13c7f58ecb53f33f08ca53984db312eb46c9675f02e2c286b85fa05747",
    "diff/audit/REPORT.md": "14f924fa998ef2a6ab68426b931b883625ce3df7a3497776eeacac52f56f27e5",
    "dns/audit/REPORT.md": "23b389f4cbefa6ceff7ce0952a3ea436874c6168363d9f374e7713669d33ff1a",
    "email/audit/REPORT.md": "07775ae643ef6768d8aa040665b9bd1b5f835ca5e7c447326bcc08fb74ccb891",
    "encoding/audit/REPORT.md": "5a4289041f581cf14c0be38b01a90e861dc8a8011c09aaf2ec0cfce8be74ee01",
    "exif/audit/REPORT.md": "7b7bc632d1273099fbc443aa489e06d074370d2be426d5dd3ebbfcf95391d532",
    "flate/audit/REPORT.md": "887e939cb0cafab6937a2c963fb6e7a8375a8ec99e0e1dc54b98ef7087d52cb6",
    "fts/audit/REDTEAM_AUDIT.md": "ae1ecc64663cf1283c058636b66ef70dead71af4c0cc15391ea9c29b5575fc82",
    "gif/audit/AUDIT_REPORT.md": "d8820ed0f662106e62fbab4978ba3dac2ce2409cc92c8a6412a9c0f9b10b40c4",
    "git/audit/REPORT.md": "d792a92d42106e66b82373bb969504e7da46bc47d93b3c4092509d56e246bc1f",
    "glob/audit/REPORT.md": "2a1830ce6b36e0728cb3c0e6b768b0bbab8828752de036226e70b3b6a1eeddb5",
    "glsl/audit/REPORT.md": "dbcb8d3c30485d8406e16d268c4693ed81e3f90bc8523d56c40afd1ba7cc43e8",
    "graph/audit/REPORT.md": "928758e65af263b8959459ddf201b076d12b5af4fb8feba9ccb0f6ac0dfe1a02",
    "graphql/audit/REPORT.md": "2d31d92c5421306dd790f63090c37ae0e8d9bce11934ed0f3d16416e4f0a7d84",
    "hcl/audit/REPORT.md": "e68d15b39a558b3123d81bfe2bbd10b87343c371b6f86a21199389a5e3f0cef1",
    "highlight/audit/REPORT.md": "1d5f52bbf0dee052f207ca85e4ca59ba46a54bbf11f3842b793cb05b46b45c0c",
    "hls/audit/REPORT.md": "6c1bd853c962ca1ce47fc3605709cef093e9835ab17c8ae1d9e30dfab5f9847e",
    "html/audit/REPORT.md": "3c259605ffd5e3e5836831d742e90cd0daab9518200aceed2b9e02045a7b0573",
    "html/audit_srcset/REPORT.md": "b4e3337b1d63f43f29e0545209be9de6c9d15b94a9a1c7e3851e5dbd934eb5a4",
    "http1/audit/REPORT.md": "2c183e3cf7332433d1d06bb550aec408ad6d367e5fa8068da027a783a551a758",
    "http2/audit/REDTEAM_REPORT.md": "4395c6bc2dc8fa8d80e2e2e49e32758ec4ee4f4810c6f5f2a2e6fd49cb40c87b",
    "http_cache/audit/README.md": "a4b72fb443ce71ab1c37c0754682bc2e2ab68ad01ed7f1d181f5f5f5331810fa",
    "hyphenation/audit/REPORT.md": "fd499f22d82409be8aa3d82270cae4a6cf2c41d861818806849672704bd0926f",
    "ical/audit/REPORT.md": "b64f7bab918be70d094e2cdf1ccb7c68ba54eff8027f5360618739507a77f00f",
    "icc/audit/REPORT.md": "b5516311703ff2d0a4b1d5c3edababf1912cb83a6b49265e41bce3d357d0e485",
    "idna/audit/REPORT.md": "31aca6e957fb4c68a31e24b3abb5abe945f48c1ac58f9aa168edbb5f435895de",
    "jq/audit/REPORT.md": "0f7878ee361373598304d54086309c5ae6d104d3c044e6a17d2af8532e06bf39",
    "json/audit/REPORT.md": "27fc36966f68a2ca93c5db9899b641ad0ee9a4e7996b1f4db55f96188c461a82",
    "json5/audit/REPORT.md": "3e1d61dc4f2210563b5b495b8ba00cc964603d45b6b922c431d4dfab5e954c91",
    "jsonpath/audit/REPORT.md": "6bea0e3e03ca621d50c1a7f84fb76431cff16d2371c8a819a15acfc523dd7b32",
    "jsonschema/audit/REDTEAM_REPORT.md": "72b2943ed05667f995a453d5918ad0d3bcfa20430e37ca14b372df4c033709e5",
    "jwt/audit/REPORT.md": "8522dc0500626d8c5bd0d861ef45ce490c99ed7c0a22fdfc6b460f8994d8c924",
    "kdl/audit/REPORT.md": "2672e798adcb9a9e7c25af425892aebabf5a7122348f29e3cae8edee07fba8f5",
    "lua/audit/AUDIT_REPORT.md": "54b70e5783597382891fc108b52f84bf8811533f971c02c762d7619d913f1063",
    "markdown/audit/REPORT.md": "ca91c25820b46c067a06ec0e6dac5ae863cc4234fcc92d802cb4a4fd050173bd",
    "markdown/audit_v030/REPORT.md": "0ba3418bc527cf474aeeecae2849821ff35ca92b0f707dde95c19e812c3c9eee",
    "mermaid/audit/REPORT.md": "1e004ad4926a91855be91c7bdb3aaba8b217d4a2ee8ae59d449751f7970193a8",
    "mime/audit/REDTEAM_REPORT.md": "aca79497612fe58af94fa169d739bfed862f9fe15e2aadfd917220d6a28fed3d",
    "mp4/audit/REPORT.md": "8c33b4a74da129af8605242d051289b65934192ca5353be2089c07fe6888e7ff",
    "mqtt/audit/REPORT.md": "2d06239a3ccdbdfc5579bc664e622c03d21db2dddd7170faea749d5dbba83a07",
    "msgpack/audit/REPORT.md": "30364478184835fdc5e87bdb893163fa794e7e768e564b6f25bc28a25bd9058a",
    "openapi/audit/REPORT.md": "1db7e86f3ac8fa2b9cfedc481a0f4915987c3f75373d0c689ed029d61c35794f",
    "opentype/audit/REPORT.md": "42829d0469c2c2326bf18ed8da2511a12d64868a82e8716100e7407ba130afef",
    "pdf/audit/REPORT.md": "c8abdd9aafddc8688d5f734dbc8887e8342a076f694fd6cfa6264d006684e72a",
    "promql/audit/REPORT.md": "80c3ac6e331d780298c6e72755cb2b1e99bda0df9dcdddd6ed94c8b080fa8f39",
    "protobuf/audit/REPORT.md": "5fb432ca4a91cf507711b0595daa4578695f321af2721dd3e13f1d73c9dcf333",
    "proxy/audit/REPORT.md": "45a7ec922b6b001aa542818ae8409c265bb6189c1864355ec11c294b3a86260c",
    "qrcode/audit/REPORT.md": "8fce3a7ae0cbb0899905bc1c511172061f75ebc82b6a2db141fd11e7e303f9b6",
    "regex/audit/REPORT.md": "108e3b779f45f29916a6e25762a18fec6e6fbda833c32b8e0826f3f912b44a5f",
    "resp/audit/REPORT.md": "ccbadbae72428434e765921b4c255cb1265b8db13fc4941f527fad65a2dbad4f",
    "rtp/audit/README.md": "f0f6db72d6cdb95f17445a9a0c3a3c190d8c4e3545f2d0b8d7b222f0aae15fca",
    "sdp/audit/REPORT.md": "0d25e8239e8b4cb63789f913d09c231bdac3d889cfac91601b73b8c08800c483",
    "semver/audit/REPORT.md": "72afea41acb9e8902539bb3b7c16b6fb0123d204e44a04a1ed9e9112a82f9662",
    "sql/audit/REPORT.md": "b42323e5763442e0040f7ff660e9a500b7de8d7351ef4945b673ed666bf5e7f3",
    "sse/audit/REPORT.md": "091c19b78b3ae8b75c7a2baee3f8cd45dd7d6e5db255f0825fc8e6ac9935c444",
    "ssh/audit/REPORT.md": "a27a2c147554f0eed68f51a71cdf065ff5d0cb7ebcc74686e760e2cd84e25eb5",
    "structured_fields/audit/REPORT.md": "a697874868c8ca334def24a6f74ec1d708ae3dc9e5a165a9d7413a11b94341c3",
    "stun/audit/README.md": "1a51f2fc5d612fb42ab5306f32b92cff802ca3b57672a51526c1724586fe6373",
    "svg/audit/REPORT.md": "bc16cff3bf72a89075338f874f6a8a9001f746b18d4d747d943955a854b6e5f5",
    "tar/audit/REPORT.md": "b5b32a6e637db8d2d8dec726baf5ba658d4d862b217c2655086b1744ce7c684b",
    "template/audit/REPORT.md": "b530738c0138fb8ecc273766130d53e27d58aa3bf289586b551da55f0d95d595",
    "texmath/audit/REPORT.md": "e893753f5bd97275393ca0713893adb30888e03b8097e71eec536514876730bb",
    "time/audit/REPORT.md": "207a9245354c18d925e5bb49c24d50dd12f472abcc6000f8e07521b82bd2d53e",
    "toml/audit/REPORT.md": "fcefffa1b5b857e9f47ebc46d847ff9f7ccc6672a079c75c8bb7866d4647efcc",
    "unicode_bidi/audit/REPORT.md": "3c1db8e45cf1f6a8793f2a7277a0a98526551ed8bfea6fb79b4eefa7f2e2fed2",
    "unicode_linebreak/audit/REPORT.md": "413e6d8096d9cd8a23aec2ee834de0a532f383c2ece2c4957331ba73b98f41ee",
    "unicode_segment/audit/REPORT.md": "332c3b1247ad6d57461577af01ac0a95162a4cd2dabeab95afdcd2a0958ca4c4",
    "url/audit/REPORT.md": "3fb4c784d2f067b635b0d37b6ab78050a132403dc3731bfb80943d4b1b90646e",
    "url/audit_data/REPORT.md": "5244ca012419e0fdc6d3d7bb78bbecb2a768ad220ea2400e87b1350ea8b31205",
    "uuid/audit/REPORT.md": "c8b53e9f0a9613e72ec81a9315b77c695502e4ef1c5f9ba61255024c4d5a4856",
    "wasm/audit/REPORT.md": "5d274e326543f744e69eeaef7ed34e7d78940095e32228d474f735fbde1d461e",
    "webm/audit/REPORT.md": "a4d478d0a40ecf5f74b5dfc092541291ffc1f9bbbb65474f086ddf69212fad24",
    "webp/audit/AUDIT_REPORT.md": "c6e4192abf891a735af872cb3db673dcdeb97bd73014c222c5de4952c009a124",
    "websocket/audit/REPORT.md": "0d3e645d7d87d7be3893d4825eb0fdc2556b7078dd7236a4952185ae73774d56",
    "webvtt/audit/AUDIT_REPORT.md": "8df94a237d7a9a2211910adcb1cc4fd257bfbf7a352d8d81d795604540fd6ce9",
    "wgsl/audit/AUDIT_REPORT.md": "12b8adc255371485d27398d3f0b831f3d0cb90a0da45d9926b45a53cb5bb40ee",
    "woff2/audit/REPORT.md": "dec620417129c1c78e2272b15065217a6baecc0f22ca294528d75fdbbefe1371",
    "xml/audit/REPORT.md": "fa85d22056b3a6be25e52f17b89b813d8654283d78157efab8052eeef95b05b3",
    "xpath/audit/REPORT.md": "754e6f9f5cba1b1df741c536adc15be499bb16a2a0ea395f514666c00feb7588",
    "yaml/audit/REPORT.md": "b79248761068843ed81f00c7adb6ba7a7e614983741fd18875b9448a271c592d",
    "zip/audit/REPORT.md": "8c61817dfd152d88141817896aa9320ec60d6c10cb68aa71b341b84e15dba188",
    "zstd/audit/REPORT.md": "b4a68e8991cab2d3c841f29f29bb42c57d0fa5c286f0499803b92aaa70cede07",
}

OUTPUTS = tuple(f"packages/{path}" for path in SNAPSHOT)
PACKAGES = tuple(sorted({path.split("/")[0] for path in SNAPSHOT}))
SOURCES = tuple(f"docs/data/audit/{package}.json" for package in PACKAGES)


def check_format(value, pattern, field, *, nullable=False):
    if nullable and value is None:
        return
    if not isinstance(value, str) or not pattern.fullmatch(value):
        raise DocError(f"invalid {field}")


def check_line(value, field, *, nullable=False):
    if nullable and value is None:
        return
    if type(value) is not int or value < 1:
        raise DocError(f"invalid {field}")


def validate_report(row, expected_package):
    object_fields(row, ("package", "path", "source_commit", "source_blob", "target_rev",
                        "scope", "findings", "open_count", "reviews"))
    path = row["path"]
    if (not isinstance(path, str) or path not in OUTPUTS
            or row["package"] != expected_package or path.split("/")[1] != expected_package):
        raise DocError("unexpected audit package or report path")
    if row["source_commit"] != SOURCE_COMMIT:
        raise DocError("source_commit differs from the pinned audit snapshot")
    check_format(row["source_blob"], BLOB, "source_blob")
    check_format(row["target_rev"], REV, "target_rev", nullable=True)
    scope = object_fields(row["scope"], ("package_dir", "source_line"))
    if scope["package_dir"] != f"packages/{expected_package}":
        raise DocError("audit scope package_dir differs from the report package")
    check_line(scope["source_line"], "scope source_line", nullable=True)

    if not isinstance(row["findings"], list):
        raise DocError("findings must be a list")
    for item in row["findings"]:
        object_fields(item, ("id", "severity", "status", "fix_rev", "line"))
        check_format(item["id"], FINDING_ID, "finding ID")
        severity, status = item["severity"], item["status"]
        if (severity is not None and not isinstance(severity, str)) or severity not in SEVERITIES:
            raise DocError("invalid finding severity")
        if not isinstance(status, str) or status not in STATUSES:
            raise DocError("invalid finding status")
        check_format(item["fix_rev"], REV, "fix_rev", nullable=True)
        if item["fix_rev"] is not None and status != "fixed":
            raise DocError("fix_rev requires fixed status")
        check_line(item["line"], "finding line")
    finding_ids = {item["id"] for item in key_order(row["findings"], "id")}
    open_count = sum(item["status"] == "open" for item in row["findings"])
    if type(row["open_count"]) is not int or row["open_count"] != open_count:
        raise DocError("open_count differs from the number of open findings")

    if not isinstance(row["reviews"], list):
        raise DocError("reviews must be a list")
    for review in row["reviews"]:
        object_fields(review, ("line", "rev", "date", "conclusion", "open_ids"))
        check_line(review["line"], "review line")
        check_format(review["rev"], REV, "review rev", nullable=True)
        check_format(review["date"], re.compile(r"20\d\d-\d\d-\d\d"), "review date", nullable=True)
        if not isinstance(review["conclusion"], str) or review["conclusion"] not in REVIEW_CONCLUSIONS:
            raise DocError("invalid review conclusion")
        open_ids = review["open_ids"]
        if open_ids is not None:
            if (not isinstance(open_ids, list)
                    or any(not isinstance(item, str) or item not in finding_ids for item in open_ids)
                    or len(set(open_ids)) != len(open_ids)):
                raise DocError("invalid review open_ids")
    key_order(row["reviews"], "line")

    fingerprint = sha256(json_text(row).encode("utf-8")).hexdigest()
    if fingerprint != SNAPSHOT[path.removeprefix("packages/")]:
        raise DocError("source_blob or audit metadata differs from the pinned snapshot")


def load_reports(root):
    reports = []
    for package, source in zip(PACKAGES, SOURCES):
        envelope = object_fields(read_json(root / source), ("schema_version", "reports"))
        schema_version(envelope["schema_version"], 1)
        if not isinstance(envelope["reports"], list):
            raise DocError(f"{source}: reports must be a list")
        for row in envelope["reports"]:
            try:
                validate_report(row, package)
            except DocError as error:
                path = row.get("path", source) if isinstance(row, dict) else source
                raise DocError(f"{path}: {error}") from error
            reports.append(row)
    ordered = key_order(reports, "path")
    if {row["path"] for row in ordered} != set(OUTPUTS):
        raise DocError("audit reports differ from the pinned snapshot inventory")
    return ordered


def validate(root):
    for report in load_reports(root):
        path = report["path"]
        text = (root / path).read_text(encoding="utf-8")
        markers = list(generation_markers(text))
        if [(kind, scope) for _, kind, scope in markers] != [
            ("begin", "audit_reports"), ("end", "audit_reports"),
        ]:
            raise DocError(f"{path}: expected one ordered audit_reports generation block")
        begin, end = (line for line, _, _ in markers)
        lines = text.split("\n")
        body_ids = set(FINDING_ID.findall("\n".join(lines[:begin - 1] + lines[end:])))
        missing = sorted({item["id"] for item in report["findings"]} - body_ids)
        if missing:
            raise DocError(f"{path}: finding IDs missing from report body: {', '.join(missing)}")


def format_counts(counts):
    return ", ".join(f"{name}: {count}" for name, count in sorted(counts.items())) or "none recorded"


def render_report(report):
    original = f"{SOURCE_URL}/{report['path']}"
    target = f"`{report['target_rev']}`" if report["target_rev"] else "unspecified in the report"
    severity = Counter(item["severity"] or "unspecified" for item in report["findings"])
    status = Counter(item["status"] for item in report["findings"])
    open_items = [f"`{item['id']}`"
                  for item in report["findings"] if item["status"] == "open"]
    if open_items:
        open_summary = f"Open ({report['open_count']}): {', '.join(open_items)}"
    elif status["unspecified"]:
        open_summary = (
            f"Disposition: no later disposition recorded for {status['unspecified']} findings "
            "at the audited revision (see body)"
        )
    else:
        open_summary = "Open: 0"
    reviews = report["reviews"]
    final = next((review for review in reviews if review["conclusion"] == "signed-off"), None)
    if final is None and reviews:
        final = reviews[-1]
    review_summary = str(len(reviews))
    if final:
        review_summary += f" ({final['conclusion'].replace('-', ' ')}"
        if final["rev"]:
            review_summary += f" at `{final['rev']}`"
        review_summary += ")"
    scope_line = report["scope"]["source_line"]
    scope = f" · [Scope]({original}#L{scope_line})" if scope_line else ""
    return "\n".join([
        f"**Historical audit** · [Report at the source commit]({original}){scope} · Audited revision: {target}",
        "",
        f"- Findings by severity: {format_counts(severity)}. Recorded status: {format_counts(status)}.",
        f"- {open_summary}",
        f"- Recorded review rounds: {review_summary}",
    ])


def render(root):
    return {report["path"]: render_report(report) for report in load_reports(root)}
