//! The committed `api/openapi.json` must match the handlers, because the
//! clients are generated from it. `UPDATE_OPENAPI=1 cargo test -p api
//! --test openapi` rewrites it (skill `api-change`).

use std::path::Path;

#[test]
fn the_committed_openapi_document_is_current() {
    let generated = api::openapi().to_pretty_json().unwrap() + "\n";
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../../api/openapi.json");
    if std::env::var_os("UPDATE_OPENAPI").is_some() {
        std::fs::create_dir_all(path.parent().unwrap()).unwrap();
        std::fs::write(&path, &generated).unwrap();
        return;
    }
    let committed = std::fs::read_to_string(&path).unwrap_or_default();
    assert!(
        committed == generated,
        "api/openapi.json is out of date; run `UPDATE_OPENAPI=1 cargo test -p api --test openapi` \
         in server/ and commit the result"
    );
}
