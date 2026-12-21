import std;
import archive_cpio from "..";

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}

fn make_rec(magic_ok: bool, name: const u8[:], fsz: i64, trunc: bool) -> u8[>..] {
    var b = str(if magic_ok { "070701" } else { "070700" });
    for i in 48 { b.push(48); }
    b.append("0000000");
    b.push((48 + fsz) as! u8);
    for i in 32 { b.push(48); }
    let nsz = name.len + 1;
    b.append("0000000");
    b.push(if nsz < 10 { (48 + nsz) as! u8 } else { (55 + nsz) as! u8 });
    b.append("00000000");
    b.append(name);
    b.push(0);
    while (b.len % 4) != 0 { b.push(0); }
    let actual_pay = if trunc && fsz > 0 { fsz - 1 } else { fsz };
    for i in actual_pay { b.push(65); }
    return b;
}

fn main() {
    var idx: i64 = 0;
    for m_ok in 2 {
        for p_kind in 4 {
            for trunc in 2 {
                for bud_ok in 2 {
                    let name = if p_kind == 0 { "ok.k" } else if p_kind == 1 { "TRAILER!!!" } else if p_kind == 2 { "../bad" } else { "/abs" };
                    let fsz = if p_kind == 1 { 0 } else { 4 };
                    let raw = make_rec(m_ok == 1, name, fsz, trunc == 1);
                    let bud = if bud_ok == 1 { 16 } else { 2 };
                    let expected = m_ok == 1 && (p_kind == 0 || p_kind == 1) && (p_kind == 1 || (trunc == 0 && bud_ok == 1));
                    var rec = archive_cpio::CpioRecord { .. };
                    let rc = archive_cpio::parse_record(raw[..], bud, rec);
                    let actual = rc == 0;
                    let post = if expected {
                        rec.is_trailer == (p_kind == 1) && rec.file_size == fsz
                    } else {
                        rec.next_offset == 0 && rc != 0
                    };
                    law(idx, expected, actual, post);
                    idx += 1;
                }
            }
        }
    }
    var enc: u8[256] = [0; 256];
    var elen: i64 = 0;
    let erc = archive_cpio::encode_record("src/a.k", "hello", enc, elen);
    var rec = archive_cpio::CpioRecord { .. };
    var pay: u8[16] = [0; 16];
    var plen: i64 = 0;
    let xrc = archive_cpio::extract_data(enc[0..elen], 64, rec, pay, plen);
    var tlen: i64 = 0;
    let trc = archive_cpio::encode_trailer(enc, tlen);
    var trec = archive_cpio::CpioRecord { .. };
    let ptrc = archive_cpio::parse_record(enc[0..tlen], 64, trec);
    let rt_ok = erc == 0 && xrc == 0 && plen == 5 && pay[0..5] == "hello" &&
                trc == 0 && ptrc == 0 && trec.is_trailer && archive_cpio::is_cpio_newc(enc[0..tlen]);
    law(idx, true, erc == 0 && xrc == 0, rt_ok);
}
