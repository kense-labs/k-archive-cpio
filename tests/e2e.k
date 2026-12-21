import std;
import archive_cpio from "..";

fn build_rec(magic: const u8[:], name: const u8[:], payload: const u8[:]) -> u8[>..] {
    var b = str(magic);
    // Pad from 6 to 54 (48 zeros)
    for i in 48 { b.push(48); }
    // filesize (8 hex, small <16)
    b.append("0000000");
    b.push((48 + payload.len) as! u8);
    // 62..94 (32 zeros)
    for i in 32 { b.push(48); }
    // namesize (include NUL, <= 15)
    let nsz = name.len + 1;
    b.append("0000000");
    b.push(if nsz < 10 { (48 + nsz) as! u8 } else { (55 + nsz) as! u8 });
    // check field 102..110 (8 zeros)
    b.append("00000000");
    b.append(name);
    b.push(0);
    while (b.len % 4) != 0 { b.push(0); }
    b.append(payload);
    while (b.len % 4) != 0 { b.push(0); }
    return b;
}

fn main() {
    var rec = archive_cpio::CpioRecord { .. };
    let good = build_rec("070701", "a.txt", "hello");
    assert(archive_cpio::parse_record(good[..], 64, rec) == 0);
    assert(!rec.is_trailer && rec.name[..] == "a.txt" && rec.file_size == 5);

    let evil = build_rec("070701", "../x", "hi");
    let rc_e = archive_cpio::parse_record(evil[..], 64, rec);
    assert(rc_e == 3 && archive_cpio::cpio_diagnostic(rc_e) == "unsafe_path");

    let tr = build_rec("070701", "TRAILER!!!", "");
    assert(archive_cpio::parse_record(tr[..], 64, rec) == 0 && rec.is_trailer);

    // Invalid magic, lowercase hex, bad hex, max_file cap, missing NUL, truncated payload & diagnostic
    assert(archive_cpio::parse_record("bad", 64, rec) == 1);
    var lo = build_rec("070701", "abcdefghi", "");
    lo[101] = 97; // 'a' = 10
    assert(archive_cpio::parse_record(lo[..], 64, rec) == 0 && rec.name[..] == "abcdefghi");
    var bad_hex = build_rec("070701", "a.txt", "hello");
    bad_hex[61] = 122; // 'z'
    assert(archive_cpio::parse_record(bad_hex[..], 64, rec) == 2);
    assert(archive_cpio::parse_record(good[..], 2, rec) == 4);
    var nonul = build_rec("070701", "a.txt", "hello");
    nonul[115] = 120; // overwrite NUL
    assert(archive_cpio::parse_record(nonul[..], 64, rec) == 4);
    assert(archive_cpio::parse_record(good[..good.len - 4], 64, rec) == 4);
    assert(archive_cpio::cpio_diagnostic(4) == "truncated_record");

    // is_cpio_newc, encode_record, encode_trailer, extract_data
    assert(archive_cpio::is_cpio_newc(good[..]) && !archive_cpio::is_cpio_newc("bad"));
    var enc: u8[256] = [0; 256];
    var elen: i64 = 0;
    assert(archive_cpio::encode_record("src/a.k", "hello", enc, elen) == 0 && elen > 110);
    var pay: u8[16] = [0; 16];
    var plen: i64 = 0;
    assert(archive_cpio::extract_data(enc[0..elen], 64, rec, pay, plen) == 0);
    assert(plen == 5 && pay[0..5] == "hello" && rec.name[..] == "src/a.k");
    assert(archive_cpio::encode_trailer(enc, elen) == 0);
    assert(archive_cpio::parse_record(enc[0..elen], 64, rec) == 0 && rec.is_trailer);
    print("E2E OK");
}
