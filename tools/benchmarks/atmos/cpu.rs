// Benchmark-only BYOND call_ext probe. Values are cumulative process and DM-thread milliseconds.
use std::cell::RefCell;
use std::ffi::{c_char, c_int, c_void, CString};
#[repr(C)]
#[derive(Default)]
struct FileTime {
    low: u32,
    high: u32,
}
impl FileTime {
    fn ticks(&self) -> u64 {
        (u64::from(self.high) << 32) | u64::from(self.low)
    }
}
type Handle = *mut c_void;
type Times = unsafe extern "system" fn(
    Handle,
    *mut FileTime,
    *mut FileTime,
    *mut FileTime,
    *mut FileTime,
) -> i32;
#[link(name = "kernel32")]
extern "system" {
    fn GetCurrentProcess() -> Handle;
    fn GetCurrentThread() -> Handle;
    fn GetProcessTimes(
        h: Handle,
        a: *mut FileTime,
        b: *mut FileTime,
        k: *mut FileTime,
        u: *mut FileTime,
    ) -> i32;
    fn GetThreadTimes(
        h: Handle,
        a: *mut FileTime,
        b: *mut FileTime,
        k: *mut FileTime,
        u: *mut FileTime,
    ) -> i32;
}
unsafe fn milliseconds(handle: Handle, times: Times) -> f64 {
    let (mut a, mut b, mut k, mut u) = (
        FileTime::default(),
        FileTime::default(),
        FileTime::default(),
        FileTime::default(),
    );
    if times(handle, &mut a, &mut b, &mut k, &mut u) == 0 {
        return -1.;
    }
    (k.ticks() + u.ticks()) as f64 / 10000.
}
thread_local! { static RESULT: RefCell<CString> = RefCell::new(CString::default()); }
#[no_mangle]
pub unsafe extern "C" fn bench_cpu(_: c_int, _: *const *const c_char) -> *const c_char {
    let process = milliseconds(GetCurrentProcess(), GetProcessTimes);
    let thread = milliseconds(GetCurrentThread(), GetThreadTimes);
    RESULT.with(|slot| {
        let mut value = slot.borrow_mut();
        *value = CString::new(format!("{process:.3} {thread:.3}")).unwrap();
        value.as_ptr()
    })
}
