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
    fn OpenProcess(access: u32, inherit: i32, pid: u32) -> Handle;
    fn CloseHandle(handle: Handle) -> i32;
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

// Timing the child independently keeps off-process computation in the total.
#[no_mangle]
pub unsafe extern "C" fn bench_worker_cpu(
    argc: c_int,
    argv: *const *const c_char,
) -> *const c_char {
    let mut ms = -1.0;
    if argc == 1 && !argv.is_null() && !(*argv).is_null() {
        if let Some(pid) = std::ffi::CStr::from_ptr(*argv)
            .to_str()
            .ok()
            .and_then(|s| s.parse::<u32>().ok())
        {
            let handle = OpenProcess(0x1000, 0, pid); // PROCESS_QUERY_LIMITED_INFORMATION
            if !handle.is_null() {
                ms = milliseconds(handle, GetProcessTimes);
                CloseHandle(handle);
            }
        }
    }
    RESULT.with(|slot| {
        let mut value = slot.borrow_mut();
        *value = CString::new(format!("{ms:.3}")).unwrap();
        value.as_ptr()
    })
}
