namespace archive_cpio_core;

import std;

fn hex_nibble(b: u8) -> i64 {
    if b >= 48 && b <= 57 { return b as i64 - 48; }
    if b >= 65 && b <= 70 { return b as i64 - 55; }
    if b >= 97 && b <= 102 { return b as i64 - 87; }
    return -1;
}

fn parse_hex8(s: const u8[:], off: i64) -> i64, bool {
    if off + 8 > s.len {
        return 0, false;
    }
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

fn align4(n: i64) -> i64 {
    return (n + 3) & (~3);
}
