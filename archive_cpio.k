namespace archive_cpio;

import std;
import .internal.archive_cpio_core;

struct CpioRecord {
    name:        u8[..63] = "",
    file_size:   i64      = 0,
    is_trailer:  bool     = false,
    next_offset: i64      = 0,
}

inline fn cpio_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "invalid_magic"; }
    if rc == 2 { return "invalid_hex_field"; }
    if rc == 3 { return "unsafe_path"; }
    return "truncated_record";
}

inline fn is_cpio_newc(buf: const u8[:]) -> bool {
    return buf.len >= 110
        && buf[0] == 48 && buf[1] == 55 && buf[2] == 48
        && buf[3] == 55 && buf[4] == 48 && buf[5] == 49;
}

inline fn parse_record(buf: const u8[:], max_file: i64, out: CpioRecord&) -> i64 {
    out.name = "";
    out.file_size = 0;
    out.is_trailer = false;
    out.next_offset = 0;
    if !is_cpio_newc(buf) {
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
        out.name = name;
        out.file_size = 0;
        out.is_trailer = true;
        out.next_offset = archive_cpio_core::align4(name_end);
        return 0;
    }
    if name[0] == 47 || archive_cpio_core::has_dotdot(name) {
        return 3;
    }
    let data_off = archive_cpio_core::align4(name_end);
    let next_off = archive_cpio_core::align4(data_off + fsize);
    if data_off + fsize > buf.len {
        return 4;
    }
    out.name = name;
    out.file_size = fsize;
    out.is_trailer = false;
    out.next_offset = next_off;
    return 0;
}

inline fn encode_record(name: const u8[:], payload: const u8[:], out: u8[:], out_len: i64&) -> i64 {
    out_len = 0;
    if name.len == 0 || name.len > 63 {
        return 3;
    }
    if name != "TRAILER!!!" && (name[0] == 47 || archive_cpio_core::has_dotdot(name)) {
        return 3;
    }
    let nsize = name.len + 1;
    let name_end = 110 + nsize;
    let data_off = archive_cpio_core::align4(name_end);
    let total = archive_cpio_core::align4(data_off + payload.len);
    if total > out.len {
        return 4;
    }
    out[0] = 48; out[1] = 55; out[2] = 48; out[3] = 55; out[4] = 48; out[5] = 49;
    for i in 6..110 {
        out[i] = 48;
    }
    archive_cpio_core::write_hex8(out, 54, payload.len);
    archive_cpio_core::write_hex8(out, 94, nsize);
    for i in name.len {
        out[110 + i] = name[i];
    }
    out[110 + name.len] = 0;
    for i in name_end..data_off {
        out[i] = 0;
    }
    for i in payload.len {
        out[data_off + i] = payload[i];
    }
    for i in (data_off + payload.len)..total {
        out[i] = 0;
    }
    out_len = total;
    return 0;
}

inline fn encode_trailer(out: u8[:], out_len: i64&) -> i64 {
    return encode_record("TRAILER!!!", "", out, out_len);
}

inline fn extract_data(buf: const u8[:], max_file: i64, rec: CpioRecord&, data: u8[:], out_len: i64&) -> i64 {
    out_len = 0;
    let rc = parse_record(buf, max_file, rec);
    if rc != 0 {
        return rc;
    }
    if rec.is_trailer {
        return 0;
    }
    if rec.file_size > data.len {
        rec.next_offset = 0;
        return 4;
    }
    let data_off = archive_cpio_core::align4(110 + rec.name.len + 1);
    for i in rec.file_size {
        data[i] = buf[data_off + i];
    }
    out_len = rec.file_size;
    return 0;
}
