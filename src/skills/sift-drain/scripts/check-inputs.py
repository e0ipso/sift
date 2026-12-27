"""Batch input records from the shell scanner's NUL-delimited find output."""

import os
import re
import stat
import subprocess
import sys


OBJECT_HASH = re.compile(rb"[0-9a-f]{40}(?:[0-9a-f]{24})?")


def mode_field(mode):
    return stat.filemode(mode).encode("ascii")


def member(worktree, relative):
    path = os.path.join(worktree, relative)
    mode = os.lstat(path).st_mode
    fields = (relative.hex().encode("ascii"), mode_field(mode))
    if stat.S_ISDIR(mode):
        return (b"directory",) + fields, None
    if stat.S_ISREG(mode):
        return (b"file",) + fields, path
    if not stat.S_ISLNK(mode):
        raise OSError("unsupported input {!r}".format(path))

    target = os.readlink(path)
    target_path = os.path.join(os.path.dirname(path), target)
    parent = os.path.dirname(target_path)
    while parent.strip(b"/"):
        if stat.S_ISLNK(os.lstat(parent).st_mode):
            raise OSError("symlink in link target path {!r}".format(parent))
        parent = os.path.dirname(parent)
    target_mode = os.lstat(target_path).st_mode
    if not stat.S_ISREG(target_mode):
        raise OSError("link target must be a direct regular file {!r}".format(target_path))
    # The v1 manifest includes the newline that readlink prints after the target.
    target_field = (target + b"\n").hex().encode("ascii")
    return (b"link",) + fields + (target_field, mode_field(target_mode)), target_path


def git_path(path):
    """Keep filename bytes in Git's C-quoted, line-delimited path input."""
    escaped = path.replace(b"\\", b"\\\\").replace(b'"', b'\\"').replace(b"\n", b"\\n")
    return b'"' + escaped + b'"\n'


def write_records(records):
    paths = b"".join(git_path(path) for _, path in records if path is not None)
    hashes = iter(())
    status = 0
    if paths:
        # Keep the caller's Git context, which determines the object format.
        result = subprocess.run(
            ["git", "hash-object", "--no-filters", "--stdin-paths"],
            input=paths,
            stdout=subprocess.PIPE,
        )
        hashes = iter(result.stdout.splitlines())
        status = result.returncode
    for fields, path in records:
        if path is not None:
            digest = next(hashes, b"")
            if not OBJECT_HASH.fullmatch(digest):
                return False
            fields += (digest,)
        sys.stdout.buffer.write(b"\t".join(fields) + b"\n")
    return status == 0 and next(hashes, None) is None


def main(worktree):
    paths = sys.stdin.buffer.read().split(b"\0")
    if paths.pop():
        return 1
    records = []
    complete = True
    for path in paths:
        try:
            records.append(member(worktree, path[2:]))
        except OSError as error:
            print("check-inputs: {}".format(error), file=sys.stderr)
            complete = False
            break
    if not write_records(records):
        return 1
    return 0 if complete else 1


try:
    sys.exit(main(os.fsencode(sys.argv[1])))
except OSError as error:
    print("check-inputs: {}".format(error), file=sys.stderr)
    sys.exit(1)
