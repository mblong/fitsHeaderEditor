#!/usr/bin/env python3
"""
addFitsKeyword.py - Add or update any keyword in FITS file headers
                    while preserving each file's modification date.

Usage:
    python3 addFitsKeyword.py <path_prefix> <KEYWORD> <value>

Example:
    python3 addFitsKeyword.py "/Users/me/data/M31_Light_" FILTER "OPTOLONG L-EXTREME"
    python3 addFitsKeyword.py "/Users/me/data/M31_Light_001" OBJECT "M31"

Finds all .fit and .fits files whose names start with the basename of
path_prefix, then adds or updates the given keyword in each file's header.
"""

import sys
import os
from astropy.io import fits


def update_keyword(filepath, keyword, value):
    stat_info = os.stat(filepath)
    original_atime = stat_info.st_atime
    original_mtime = stat_info.st_mtime

    try:
        with fits.open(filepath, mode='update') as hdul:
            header = hdul[0].header
            if keyword in header:
                old_value = header[keyword]
                header[keyword] = value
                action = f"Updated {keyword}: '{old_value}' -> '{value}'"
            elif keyword == 'FILTER' and 'OBJECT' in header:
                header.insert('OBJECT',
                              (keyword, value, 'Filter used for observation'),
                              after=True)
                action = f"Added {keyword}='{value}' after OBJECT"
            else:
                header[keyword] = value
                action = f"Added {keyword}='{value}'"
            hdul.flush()

        os.utime(filepath, (original_atime, original_mtime))
        return True, action

    except Exception as e:
        return False, f"Error: {e}"


def find_matching_files(path_prefix):
    directory = os.path.dirname(path_prefix)
    name_prefix = os.path.basename(path_prefix)

    if not directory:
        directory = '.'

    if not os.path.isdir(directory):
        print(f"Error: Directory not found: {directory}")
        sys.exit(1)

    matches = []
    for entry in os.listdir(directory):
        full_path = os.path.join(directory, entry)
        if not os.path.isfile(full_path):
            continue
        if not entry.startswith(name_prefix):
            continue
        ext = os.path.splitext(entry)[1].lower()
        if ext in ('.fit', '.fits'):
            matches.append(full_path)

    return sorted(matches)


def main():
    if len(sys.argv) != 4:
        print("Usage: python3 addFitsKeyword.py <path_prefix> <KEYWORD> <value>")
        print('Example: python3 addFitsKeyword.py "/Users/me/data/M31_" FILTER "OPTOLONG L-EXTREME"')
        sys.exit(1)

    path_prefix = sys.argv[1]
    keyword = sys.argv[2].upper()
    value = sys.argv[3]

    files = find_matching_files(path_prefix)

    if not files:
        print(f"No .fit or .fits files found matching: {path_prefix}")
        sys.exit(0)

    print(f"Found {len(files)} matching file(s):")
    for f in files:
        print(f"  {os.path.basename(f)}")
    print()

    success_count = 0
    fail_count = 0

    for filepath in files:
        filename = os.path.basename(filepath)
        success, message = update_keyword(filepath, keyword, value)
        status = "OK  " if success else "FAIL"
        print(f"[{status}] {filename}: {message}")
        if success:
            success_count += 1
        else:
            fail_count += 1

    print()
    print(f"Done. {success_count} succeeded, {fail_count} failed.")


if __name__ == "__main__":
    main()
