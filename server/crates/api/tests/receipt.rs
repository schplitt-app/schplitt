//! HTTP behaviour of the receipt routes, with everything in memory. The
//! fake verifier signs every request with "Bearer good" in as Alice.

mod support;

use axum::body::{Body, to_bytes};
use axum::http::{Method, Request, Response, StatusCode, header};
use serde_json::{Value, json};
use support::{Fakes, header_of, json_body};

/// A small file that passes as a JPEG; `n` makes its content differ.
fn jpeg(n: u8) -> Vec<u8> {
    vec![0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, b'J', b'F', b'I', b'F', n]
}

/// A `UUIDv7` that differs by `n`.
fn id(n: u32) -> String {
    format!("01900000-0000-7000-8000-{n:012x}")
}

async fn send(fakes: &Fakes, method: Method, path: &str, body: Body) -> Response<Body> {
    let request = Request::builder()
        .method(method)
        .uri(path)
        .header(header::AUTHORIZATION, "Bearer good")
        .header(header::CONTENT_TYPE, "application/json")
        .body(body)
        .unwrap();
    fakes.send(request).await
}

/// Alice's group with an expense she paid; returns its receipts path.
async fn dinner(fakes: &Fakes) -> String {
    let trip = json_body(
        send(
            fakes,
            Method::POST,
            "/api/v1/groups",
            Body::from(json!({ "name": "Trip", "baseCurrency": "EUR" }).to_string()),
        )
        .await,
    )
    .await;
    let group = trip["id"].as_str().unwrap();
    let alice = trip["me"].as_str().unwrap();
    let expense = json_body(
        send(
            fakes,
            Method::POST,
            &format!("/api/v1/groups/{group}/expenses"),
            Body::from(
                json!({
                    "title": "Dinner", "spentOn": "2026-11-01", "amount": 9000,
                    "currency": "EUR", "payers": [{ "memberId": alice, "amount": 9000 }], "splitMethod": "equal",
                    "shares": [{ "memberId": alice }],
                })
                .to_string(),
            ),
        )
        .await,
    )
    .await;
    format!(
        "/api/v1/groups/{group}/expenses/{}/receipts",
        expense["id"].as_str().unwrap()
    )
}

async fn upload(fakes: &Fakes, receipts: &str, receipt: &str, file: Vec<u8>) -> Response<Body> {
    send(
        fakes,
        Method::PUT,
        &format!("{receipts}/{receipt}"),
        Body::from(file),
    )
    .await
}

async fn code(response: Response<Body>, status: StatusCode) -> Value {
    assert_eq!(response.status(), status);
    json_body(response).await["code"].clone()
}

#[tokio::test]
async fn uploads_a_receipt_once_and_serves_its_file() {
    let fakes = Fakes::new();
    let receipts = dinner(&fakes).await;
    let response = upload(&fakes, &receipts, &id(1), jpeg(1)).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let receipt = json_body(response).await;
    assert_eq!(receipt["id"], id(1));
    assert_eq!(receipt["mediaType"], "image/jpeg");
    assert_eq!(receipt["size"], 11);
    assert_eq!(receipt["sha256"].as_str().unwrap().len(), 64);
    assert_eq!(receipt["version"], 1);

    let again = upload(&fakes, &receipts, &id(1), jpeg(1)).await;
    assert_eq!(again.status(), StatusCode::OK);
    assert_eq!(json_body(again).await, receipt);
    let list = json_body(send(&fakes, Method::GET, &receipts, Body::empty()).await).await;
    assert_eq!(list, json!([receipt]));

    let file = send(
        &fakes,
        Method::GET,
        &format!("{receipts}/{}", id(1)),
        Body::empty(),
    )
    .await;
    assert_eq!(file.status(), StatusCode::OK);
    assert_eq!(header_of(&file, header::CONTENT_TYPE), "image/jpeg");
    assert_eq!(header_of(&file, header::X_CONTENT_TYPE_OPTIONS), "nosniff");
    assert!(header_of(&file, header::CONTENT_SECURITY_POLICY).contains("sandbox"));
    assert!(header_of(&file, header::CONTENT_DISPOSITION).starts_with("inline"));
    let content = to_bytes(file.into_body(), 1024).await.unwrap();
    assert_eq!(content.as_ref(), jpeg(1).as_slice());
}

#[tokio::test]
async fn deleted_receipts_are_gone() {
    let fakes = Fakes::new();
    let receipts = dinner(&fakes).await;
    upload(&fakes, &receipts, &id(1), jpeg(1)).await;
    let path = format!("{receipts}/{}", id(1));
    let outdated = send(
        &fakes,
        Method::DELETE,
        &format!("{path}?version=2"),
        Body::empty(),
    )
    .await;
    assert_eq!(
        code(outdated, StatusCode::CONFLICT).await,
        "version_conflict"
    );
    let deleted = send(
        &fakes,
        Method::DELETE,
        &format!("{path}?version=1"),
        Body::empty(),
    )
    .await;
    assert_eq!(deleted.status(), StatusCode::NO_CONTENT);
    let file = send(&fakes, Method::GET, &path, Body::empty()).await;
    assert_eq!(file.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn refuses_files_that_are_no_receipts_too_large_or_misnamed() {
    let fakes = Fakes::new();
    let receipts = dinner(&fakes).await;
    let html = upload(&fakes, &receipts, &id(1), b"<html><script>".to_vec()).await;
    assert_eq!(
        code(html, StatusCode::UNPROCESSABLE_ENTITY).await,
        "not_a_receipt"
    );
    let mut large = jpeg(1);
    large.resize(65, 0);
    let large = upload(&fakes, &receipts, &id(1), large).await;
    assert_eq!(
        code(large, StatusCode::PAYLOAD_TOO_LARGE).await,
        "receipt_too_large"
    );
    let v4 = upload(
        &fakes,
        &receipts,
        "6f9619ff-8b86-4011-b42d-00cf4fc964ff",
        jpeg(1),
    )
    .await;
    assert_eq!(
        code(v4, StatusCode::UNPROCESSABLE_ENTITY).await,
        "invalid_id"
    );

    upload(&fakes, &receipts, &id(1), jpeg(1)).await;
    let other = upload(&fakes, &receipts, &id(1), jpeg(2)).await;
    assert_eq!(code(other, StatusCode::CONFLICT).await, "id_taken");
    // The first file and its thumbnail; the second file is gone.
    assert_eq!(fakes.receipt_storage.keys().len(), 2);
}

#[tokio::test]
async fn receipts_of_unknown_expenses_are_not_found() {
    let fakes = Fakes::new();
    let receipts = dinner(&fakes).await;
    let expense = receipts.split('/').nth(6).unwrap();
    let unknown = receipts.replace(expense, &id(999));
    let response = upload(&fakes, &unknown, &id(1), jpeg(1)).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
    assert_eq!(fakes.receipt_storage.keys(), Vec::<String>::new());
}

#[tokio::test]
async fn receipts_come_with_pulls_and_are_deleted_by_pushes() {
    let fakes = Fakes::new();
    let receipts = dinner(&fakes).await;
    let parts: Vec<&str> = receipts.split('/').collect();
    let (group, expense) = (parts[4], parts[6]);
    upload(&fakes, &receipts, &id(1), jpeg(1)).await;

    let pulled = json_body(
        send(
            &fakes,
            Method::GET,
            &format!("/api/v1/sync/pull?group={group}"),
            Body::empty(),
        )
        .await,
    )
    .await;
    assert_eq!(pulled["receipts"][0]["id"], id(1));

    let pushed = json_body(
        send(
            &fakes,
            Method::POST,
            "/api/v1/sync/push",
            Body::from(
                json!({ "mutations": [{
                    "type": "deleteReceipt", "id": id(50), "groupId": group,
                    "expenseId": expense, "receiptId": id(1), "version": 1,
                }] })
                .to_string(),
            ),
        )
        .await,
    )
    .await;
    assert_eq!(pushed["results"][0]["outcome"], "applied");
    let cursor = pulled["cursor"].as_str().unwrap();
    let next = json_body(
        send(
            &fakes,
            Method::GET,
            &format!("/api/v1/sync/pull?group={group}&since={cursor}"),
            Body::empty(),
        )
        .await,
    )
    .await;
    assert_eq!(next["deletedReceiptIds"], json!([id(1)]));
}

#[tokio::test]
async fn pdfs_are_downloaded_not_shown() {
    let fakes = Fakes::new();
    let receipts = dinner(&fakes).await;
    let response = upload(&fakes, &receipts, &id(1), b"%PDF-1.7\n".to_vec()).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let file = send(
        &fakes,
        Method::GET,
        &format!("{receipts}/{}", id(1)),
        Body::empty(),
    )
    .await;
    assert_eq!(header_of(&file, header::CONTENT_TYPE), "application/pdf");
    assert!(header_of(&file, header::CONTENT_DISPOSITION).starts_with("attachment"));
}

#[tokio::test]
async fn uploads_are_refused_before_their_body_is_read() {
    let fakes = Fakes::new();
    let receipts = dinner(&fakes).await;
    // Announced as too large: refused whatever the body is.
    let request = Request::builder()
        .method(Method::PUT)
        .uri(format!("{receipts}/{}", id(1)))
        .header(header::AUTHORIZATION, "Bearer good")
        .header(header::CONTENT_LENGTH, "1000000")
        .body(Body::from(jpeg(1)))
        .unwrap();
    let response = fakes.send(request).await;
    assert_eq!(
        code(response, StatusCode::PAYLOAD_TOO_LARGE).await,
        "receipt_too_large"
    );
}

#[tokio::test]
async fn tells_its_limits() {
    let fakes = Fakes::new();
    let response = send(&fakes, Method::GET, "/api/v1/receipt-limits", Body::empty()).await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({
            "maxBytes": support::RECEIPT_MAX_BYTES,
            "maxPerExpense": 10,
            "uploadsPerHour": support::RECEIPT_UPLOADS_PER_HOUR,
        })
    );
}

#[tokio::test]
async fn a_user_adds_only_so_many_receipts_an_hour() {
    let fakes = Fakes::new();
    let limit = u32::try_from(support::RECEIPT_UPLOADS_PER_HOUR).unwrap();
    let mut n = 0;
    // An expense takes ten receipts, so the uploads go to several.
    while n < limit {
        let receipts = dinner(&fakes).await;
        for _ in 0..5.min(limit - n) {
            n += 1;
            let file = jpeg(u8::try_from(n).unwrap());
            let response = upload(&fakes, &receipts, &id(n), file).await;
            assert_eq!(response.status(), StatusCode::CREATED);
        }
    }
    let receipts = dinner(&fakes).await;

    let response = upload(&fakes, &receipts, &id(limit + 1), jpeg(200)).await;

    let retry_after: u64 = header_of(&response, header::RETRY_AFTER).parse().unwrap();
    assert!(retry_after > 3500 && retry_after <= 3600, "{retry_after}");
    assert_eq!(
        code(response, StatusCode::TOO_MANY_REQUESTS).await,
        "too_many_uploads"
    );
}

#[tokio::test]
async fn photos_have_thumbnails_and_pdfs_none() {
    let fakes = Fakes::new();
    let receipts = dinner(&fakes).await;
    upload(&fakes, &receipts, &id(1), jpeg(1)).await;
    upload(&fakes, &receipts, &id(2), b"%PDF-1.7 receipt".to_vec()).await;

    let photo = send(
        &fakes,
        Method::GET,
        &format!("{receipts}/{}/thumbnail", id(1)),
        Body::empty(),
    )
    .await;
    assert_eq!(photo.status(), StatusCode::OK);
    assert_eq!(header_of(&photo, header::CONTENT_TYPE), "image/jpeg");
    assert_eq!(
        header_of(&photo, header::CONTENT_SECURITY_POLICY),
        "default-src 'none'; sandbox"
    );
    let body = to_bytes(photo.into_body(), usize::MAX).await.unwrap();
    assert_eq!(
        &body[..],
        application::testing::FixedThumbnailMaker::PICTURE
    );

    let pdf = send(
        &fakes,
        Method::GET,
        &format!("{receipts}/{}/thumbnail", id(2)),
        Body::empty(),
    )
    .await;
    assert_eq!(code(pdf, StatusCode::NOT_FOUND).await, "no_thumbnail");
    let unknown = send(
        &fakes,
        Method::GET,
        &format!("{receipts}/{}/thumbnail", id(3)),
        Body::empty(),
    )
    .await;
    assert_eq!(unknown.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn expenses_tell_how_many_receipts_they_have() {
    let fakes = Fakes::new();
    let receipts = dinner(&fakes).await;
    upload(&fakes, &receipts, &id(1), jpeg(1)).await;
    upload(&fakes, &receipts, &id(2), jpeg(2)).await;
    let expense = receipts.trim_end_matches("/receipts");
    let group = expense.split("/expenses").next().unwrap();

    let read = json_body(send(&fakes, Method::GET, expense, Body::empty()).await).await;
    let entries = json_body(
        send(
            &fakes,
            Method::GET,
            &format!("{group}/entries"),
            Body::empty(),
        )
        .await,
    )
    .await;

    assert_eq!(read["receiptCount"], 2);
    assert_eq!(entries["entries"][0]["receiptCount"], 2);
}
