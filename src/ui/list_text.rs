//! Output buffers supplied by the virtual list views.

/// Write whole Unicode scalars and a terminator without reading output memory.
///
/// # Safety
/// For positive capacity a non-null destination must be writable for
/// `capacity` UTF-16 units and must not overlap `text`.
pub(crate) unsafe fn write(text: &str, dst: *mut u16, capacity: i32) {
    if dst.is_null() || capacity <= 0 {
        return;
    }
    let limit = capacity as usize - 1;
    let mut used = 0;
    for ch in text.chars() {
        if ch == '\0' || ch.len_utf16() > limit - used {
            break;
        }
        for &unit in ch.encode_utf16(&mut [0; 2]).iter() {
            // SAFETY: the entire scalar fits before the reserved terminator.
            unsafe { dst.add(used).write(unit) };
            used += 1;
        }
    }
    unsafe { dst.add(used).write(0) };
}

#[cfg(test)]
mod tests {
    use super::write;

    #[test]
    fn truncation_preserves_whole_scalars_and_guard() {
        let text = "م👋X";
        for (cap, expected) in [(1, ""), (2, "م"), (3, "م"), (4, "م👋"), (5, text)] {
            let mut out = [0xffff; 6];
            unsafe { write(text, out.as_mut_ptr(), cap) };
            let n = out.iter().position(|&u| u == 0).unwrap();
            assert!(n < cap as usize);
            assert_eq!(String::from_utf16(&out[..n]).unwrap(), expected);
            assert_eq!(out[cap as usize], 0xffff);
        }
    }

    #[test]
    fn absent_and_empty_buffers() {
        let mut out = [42; 2];
        unsafe {
            write("a", std::ptr::null_mut(), 1);
            write("a", out.as_mut_ptr(), 0);
            write("a", out.as_mut_ptr(), -1);
            assert_eq!(out, [42; 2]);
            write("", out.as_mut_ptr(), 2);
            assert_eq!(out, [0, 42]);
        }
    }
}
