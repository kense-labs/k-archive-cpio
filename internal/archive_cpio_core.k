namespace archive_cpio_core;

import std;

inline fn hex_nibble(b: u8) -> i64 {
    if b >= 48 && b <= 57 { return b as i64 - 48; }
    if b >= 65 && b <= 70 { return b as i64 - 55; }
    if b >= 97 && b <= 102 { return b as i64 - 87; }
    return -1;
}

inline fn parse_hex8(s: const u8[:], off: i64) -> i64, bool {
    var acc: i64 = 0;
    for i in 8 {
        let d = hex_nibble(s[off + i]);
        if d < 0 {
            return 0, false;
        }
        acc = (acc << 4) | d;
    }
    return acc, true;
}

inline fn write_hex8(buf: u8[:], off: i64, v: i64) {
    var shift: i64 = 28;
    for i in 8 {
        let nib = (v >> shift) & 0xf;
        buf[off + i] = (if nib < 10 { 48 + nib } else { 55 + nib }) as! u8;
        shift -= 4;
    }
}

inline fn align4(n: i64) -> i64 {
    return (n + 3) & (~3);
}

inline fn has_dotdot(s: const u8[:]) -> bool {
    var i: i64 = 0;
    while i + 1 < s.len {
        if s[i] == 46 && s[i + 1] == 46 {
            return true;
        }
        i += 1;
    }
    return false;
}
