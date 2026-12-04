//! `S3ReceiptStorage` against the development S3 store (`SeaweedFS` in
//! `deploy/compose.dev.yaml`), configured like the server through `S3_*`
//! in `.env`.

use super::*;

fn config() -> S3Config {
    dotenvy::dotenv().ok();
    let variable = |name: &str| {
        std::env::var(name).unwrap_or_else(|_| {
            panic!("{name} is not set; see .env.example and start deploy/compose.dev.yaml")
        })
    };
    S3Config {
        endpoint: std::env::var("S3_ENDPOINT").ok(),
        bucket: variable("S3_BUCKET"),
        region: std::env::var("S3_REGION").unwrap_or_else(|_| "us-east-1".to_owned()),
        access_key_id: variable("S3_ACCESS_KEY_ID"),
        secret_access_key: variable("S3_SECRET_ACCESS_KEY"),
    }
}

/// A key no other test run uses.
fn key(name: &str) -> String {
    let mut random = [0_u8; 8];
    getrandom::fill(&mut random).unwrap();
    format!("tests/{}/{name}", u64::from_le_bytes(random))
}

#[tokio::test]
async fn stores_reads_and_removes_files() {
    crate::tls::install_crypto_provider();
    let storage = S3ReceiptStorage::new(&config()).unwrap();
    let key = key("receipt.jpg");
    assert_eq!(storage.get(&key).await.unwrap(), None);

    storage
        .put(&key, Bytes::from_static(b"\xFF\xD8\xFFreceipt"))
        .await
        .unwrap();
    assert_eq!(
        storage.get(&key).await.unwrap(),
        Some(Bytes::from_static(b"\xFF\xD8\xFFreceipt"))
    );

    storage.delete(&key).await.unwrap();
    assert_eq!(storage.get(&key).await.unwrap(), None);
    // Removing it again is no error.
    storage.delete(&key).await.unwrap();
}

#[test]
fn the_secret_stays_out_of_debug_output() {
    let config = S3Config {
        endpoint: None,
        bucket: "receipts".to_owned(),
        region: "eu-central-1".to_owned(),
        access_key_id: "key".to_owned(),
        secret_access_key: "very-secret".to_owned(),
    };
    assert!(!format!("{config:?}").contains("very-secret"));
}
