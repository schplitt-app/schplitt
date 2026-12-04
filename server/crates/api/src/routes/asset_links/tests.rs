use super::{AndroidApp, AndroidAppError};

const FINGERPRINT: &str = "14:6D:E9:83:C5:73:06:50:D8:EE:B9:95:2F:34:FC:64:16:A0:83:42:E6:1D:BE:A8:8A:04:96:B2:3F:CF:44:E5";

#[test]
fn no_fingerprints_vouch_for_no_app() {
    assert_eq!(AndroidApp::new("de.schepel.schplitt", ""), Ok(None));
    assert_eq!(AndroidApp::new("de.schepel.schplitt", " , "), Ok(None));
}

#[test]
fn fingerprints_are_split_at_commas_and_written_in_capitals() {
    let lower = FINGERPRINT.to_ascii_lowercase();
    let app = AndroidApp::new("de.schepel.schplitt", &format!("{FINGERPRINT}, {lower}"))
        .unwrap()
        .unwrap();
    assert_eq!(app.package, "de.schepel.schplitt");
    assert_eq!(app.cert_fingerprints, [FINGERPRINT, FINGERPRINT]);
}

#[test]
fn fingerprints_must_have_32_bytes_in_hex() {
    for wrong in [
        &FINGERPRINT[3..],
        &FINGERPRINT.replace(':', ""),
        &FINGERPRINT.replace("14", "1G"),
        &format!("{FINGERPRINT}:00"),
    ] {
        assert_eq!(
            AndroidApp::new("de.schepel.schplitt", wrong),
            Err(AndroidAppError::Fingerprint(wrong.to_owned())),
            "{wrong}"
        );
    }
}

#[test]
fn the_package_must_be_an_application_id() {
    assert!(AndroidApp::new("org.example.my_app2", FINGERPRINT).is_ok());
    for wrong in [
        "schplitt",
        "de..schplitt",
        "de.1schplitt",
        "de.schepel-x.app",
        "",
    ] {
        assert_eq!(
            AndroidApp::new(wrong, FINGERPRINT),
            Err(AndroidAppError::Package(wrong.to_owned())),
            "{wrong}"
        );
    }
}
