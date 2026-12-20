namespace archive_cpio;

import std;
import .internal.archive_cpio_core;

struct CpioRecord {
    name:        u8[..63] = "",
    file_size:   i64      = 0,
    is_trailer:  bool     = false,
    next_offset: i64      = 0,
}

fn cpio_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "invalid_magic"; }
    if rc == 2 { return "invalid_hex_field"; }
    if rc == 3 { return "unsafe_path"; }
    return "truncated_record";
}

fn parse_record(buf: const u8[:], max_file: i64, out: CpioRecord&) -> i64 {
    out = CpioRecord { .. };
    if buf.len < 110 || !starts_with(buf, "070701") {
        return 1;
    }
    // In newc header: filesize at offset 54 (8 hex chars), namesize at offset 94 (8 hex chars)
    let fsize, ok_f = archive_cpio_core::parse_hex8(buf, 54);
    let nsize, ok_n = archive_cpio_core::parse_hex8(buf, 94);
    if !ok_f || !ok_n || nsize < 2 || nsize > 64 {
        return 2;
    }
    if fsize > max_file {
        return 4;
    }
    let name_end = 110 + nsize;
    if name_end > buf.len || buf[name_end - 1] != 0 {
        return 4;
    }
    let name = buf[110..name_end - 1];
    if name == "TRAILER!!!" {
        out = CpioRecord { name: name, file_size: 0, is_trailer: true, next_offset: archive_cpio_core::align4(name_end) };
        return 0;
    }
    if find(name, "..") >= 0 || name[0] == 47 {
        return 3;
    }
    let data_off = archive_cpio_core::align4(name_end);
    let next_off = archive_cpio_core::align4(data_off + fsize);
    if data_off + fsize > buf.len {
        return 4;
    }
    out = CpioRecord { name: name, file_size: fsize, is_trailer: false, next_offset: next_off };
    return 0;
}
