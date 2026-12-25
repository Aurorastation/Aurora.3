use std::io::Write;
use std::process::{Command, Stdio};

#[test]
fn child_transports_then_replays_and_exits_on_eof() {
    let mut command = Command::new(env!("CARGO_BIN_EXE_aurora-milla-worker"));
    let mut child = command
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .spawn()
        .unwrap();
    let input = b"0 519 1.5 0.01 20:0\nstep 0.25 866000\n1,1,1 M 0 1 - - 2,1,1 - - - 300 0:90\n2,1,1 M 0 1 - - - 1,1,1 - - 300\n\nretry 0.25 866000\n1,1,1 S 0 300\n\n";
    child.stdin.take().unwrap().write_all(input).unwrap();
    let out = child.wait_with_output().unwrap();
    assert!(out.status.success());
    let bytes = &out.stdout;
    assert_eq!(u32::from_le_bytes(bytes[..4].try_into().unwrap()), 2);
    // XYZ + ignition/direction/reserved byte + force/fire + two one-species (moles, energy) vectors.
    let stride = 6 + 4 + 16 + 2 * 16;
    assert_eq!(bytes.len(), 4 + 2 * stride + 4);
    let mut total = 0.0;
    for tile in bytes[4..4 + 2 * stride].chunks_exact(stride) {
        let moles = f64::from_le_bytes(tile[42..50].try_into().unwrap());
        assert!(moles > 0.0 && moles < 90.0);
        total += moles;
    }
    assert!((total - 90.0).abs() < 1e-6);
    assert_eq!(&bytes[bytes.len() - 4..], &[0; 4]); // An emptied donor produced no transfer on replay.
}
