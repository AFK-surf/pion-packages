"""Shared validators for documentation data."""

import csv
import json
import math
from pathlib import PurePosixPath
import re


class DocError(ValueError):
    """Invalid documentation data or configuration."""


def finite_number(value):
    if type(value) is int or (type(value) is float and math.isfinite(value)):
        return value
    raise DocError(f"expected a finite number, got {value!r}")


def unit(value, allowed):
    if type(value) is not str or value not in allowed:
        raise DocError(f"invalid unit {value!r}; expected one of {sorted(allowed)}")
    return value


def repo_path(value):
    """Accept canonical, repository-relative POSIX paths only."""
    if (not isinstance(value, str) or not value
            or any(ord(char) < 32 for char in value)
            or "\\" in value or ":" in value or value.startswith("~")
            or any(part in {"", ".", ".."} for part in value.split("/"))):
        raise DocError(f"expected a canonical repository-relative path, got {value!r}")
    return PurePosixPath(value)


def object_fields(value, required, optional=()):
    if not isinstance(value, dict):
        raise DocError("expected an object")
    unknown = value.keys() - set(required) - set(optional)
    missing = set(required) - value.keys()
    if unknown or missing:
        raise DocError(f"unknown fields {sorted(unknown)}; missing fields {sorted(missing)}")
    return value


def schema_version(value, expected):
    if type(value) is not int or value != expected:
        raise DocError(f"expected schema_version {expected}, got {value!r}")
    return value


def key_order(rows, *fields):
    """Validate a primary key and return rows ordered by that key."""
    ordered = {}
    for index, row in enumerate(rows, 1):
        try:
            key = tuple(row[field] for field in fields)
            if any(type(part) not in (int, str) or part == "" for part in key):
                raise DocError(f"invalid primary key {key!r}")
            if key in ordered:
                raise DocError(f"duplicate primary key {key!r}")
            ordered[key] = row
        except (DocError, KeyError, TypeError) as error:
            raise DocError(f"record {index}: {error}") from error
    try:
        return [ordered[key] for key in sorted(ordered)]
    except TypeError as error:
        raise DocError("primary key fields must use consistent types") from error


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise DocError(f"duplicate JSON field {key!r}")
        result[key] = value
    return result


def read_json(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_object,
                          parse_constant=finite_number,
                          parse_float=lambda text: finite_number(float(text)))
    except ValueError as error:
        raise DocError(f"{path.name}: {error}") from error


def read_csv(path, columns, *, primary_key):
    """Read a fixed UTF-8 header and apply the declared converters to each row."""
    try:
        with path.open(encoding="utf-8", newline="") as source:
            reader = csv.reader(source, strict=True)
            if next(reader, None) != list(columns):
                raise DocError(f"expected CSV header {', '.join(columns)}")
            rows = []
            for row in reader:
                if len(row) != len(columns):
                    raise DocError(f"line {reader.line_num}: wrong number of columns")
                try:
                    fields = {name: convert(value)
                              for (name, convert), value in zip(columns.items(), row)}
                    for value in fields.values():
                        if isinstance(value, float):
                            finite_number(value)
                    rows.append(fields)
                except ValueError as error:
                    raise DocError(f"line {reader.line_num}: {error}") from error
        return key_order(rows, *primary_key)
    except (ValueError, csv.Error) as error:
        raise DocError(f"{path.name}: {error}") from error


def json_text(value):
    return json.dumps(value, ensure_ascii=False, allow_nan=False, sort_keys=True, indent=2) + "\n"


def validate_head_to_head(*, warmup, rounds, runs):
    """Require §1.3 parity evidence before counting a comparison in a ranking."""
    if type(warmup) is not int or warmup < 1 or type(rounds) is not int or rounds < 5:
        raise DocError("head-to-head comparisons require warmup >= 1 and rounds >= 5")
    if len(runs) < 2:
        raise DocError("head-to-head comparisons require at least two implementations")
    evidence = set()
    for run in runs:
        object_fields(run, ("host", "input_sha256", "raw_stdout_sha256"))
        host, input_sha, stdout_sha = (run[field] for field in
                                       ("host", "input_sha256", "raw_stdout_sha256"))
        if not isinstance(host, str) or not host.strip():
            raise DocError("head-to-head runs require a machine identifier")
        if any(not isinstance(digest, str) or not re.fullmatch(r"[0-9a-f]{64}", digest)
               for digest in (input_sha, stdout_sha)):
            raise DocError("head-to-head runs require input and raw stdout SHA-256 digests")
        evidence.add((host, input_sha, stdout_sha))
    if len(evidence) != 1:
        raise DocError("head-to-head runs must share one machine, input and raw stdout SHA-256")
