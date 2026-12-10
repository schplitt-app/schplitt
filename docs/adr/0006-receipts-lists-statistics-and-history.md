# 6. Receipts, lists, statistics, export and history

- Status: accepted
- Date: 2026-11-29

## Context

Beyond recording entries, members keep receipts, search and filter,
see where the money went, take the data elsewhere and want to know who
changed what. Receipts may show personal data.

## Decision

### Receipts

- Files live in S3-compatible storage behind the port `ReceiptStorage`
  (`object_store` crate); self-hosters run SeaweedFS.
- JPEG, PNG, HEIC or PDF, recognised by their first bytes; at most 10 MiB
  (`RECEIPT_MAX_BYTES`) and 10 per expense. Size and permission are checked
  before the body is read.
- A user adds at most 50 receipts an hour (`RECEIPT_UPLOADS_PER_HOUR`),
  deleted ones included; more get 429 `too_many_uploads` with
  `Retry-After`. The same upload sent again counts against no limit.
  `GET /api/v1/receipt-limits` tells clients the limits, so they refuse
  a file before sending it.
- The server stores a thumbnail next to each JPEG and PNG it can read
  (a JPEG of at most 256 pixels, turned as the photo's EXIF says, at key
  `….thumbnail.jpg`), drawn with the `image` crate on a blocking thread
  and at most 256 MiB of pixels. `GET …/receipts/{receiptId}/thumbnail`
  serves it; HEIC, PDF and older receipts answer 404 `no_thumbnail` and
  clients show the file. Purging a receipt removes both.
- `PUT …/expenses/{expenseId}/receipts/{receiptId}` with a UUIDv7 the
  client chooses, so a broken upload can be repeated (same content: 200,
  other content: `id_taken`). Object key
  `receipts/{group}/{expense}/{receipt}/{sha256}`.
- Every member sees receipts; adding and deleting follow changing the
  expense. Served with `nosniff` and `default-src 'none'; sandbox`; images
  `inline`, PDFs as `attachment`.
- Deleted receipts keep their row for sync; an hourly job removes the files
  and sets `purged_at`. A daily job removes files under `receipts/` older
  than a day that no receipt has: an upload that failed after storing its
  file leaves it behind.
- The app turns photos into JPEGs (shorter edge ≤ 1920 px, quality 85),
  dropping EXIF, queues them in `receipt_uploads` and uploads after each
  push. Uploads refused for good stay visible until discarded.

### Entry list

`GET /api/v1/groups/{groupId}/entries` returns expenses and payments in one
list, newest first, paged with a cursor. Filters combine: `q` (text, at
most 100 characters, case-insensitive), `category` (ID or `none`),
`member`, and `from`/`to`. The app filters its local copy the same way.

### Statistics

`GET /api/v1/groups/{groupId}/statistics` returns totals per category, per
month (by category) and per member in the base currency, from the shares
of non-deleted expenses; payments are not spending. Same filters as the
list; with `member`, only that member's shares count. Computed on demand.
The app computes the same sums on the device.

### Export

- The clients build CSV and PDF from the data they have; the server has no
  export endpoint. A shared test case keeps both clients in step.
- All entries, oldest first; the PDF adds balances and suggested
  transfers.
- CSV: one row per entry, one column per member with their balance change,
  a sum row. Separators follow the language (German `;` and `,`), UTF-8
  with BOM, CRLF. Text cells starting with `=`, `+`, `-`, `@`, tab or CR
  get a leading `'` (CSV injection).
- Web: a print page the browser saves as PDF. App: the `pdf` package and
  the share sheet.

### Activity log

- Deferred triggers on `groups`, `group_members`, `categories`, `expenses`
  and `settlements` write one row per object and transaction into
  `activities` at commit: event, acting member, time and a JSON snapshot.
  "Before" is the previous snapshot of the same object.
- Unchanged snapshots write nothing. Side effects (a deleted category)
  write hidden rows.
- `GET /api/v1/groups/{groupId}/activities` pages the log for every member
  and computes the changed fields. The app shows it online only.
- Kept for good; snapshots keep names as they were.

## Consequences

Self-hosters back up one more store. Export changes have to be made in
both clients. Search and statistics read all of a group's rows, which is
fine at normal group sizes; a trigram index can follow. New fields of
entries need changes to the activity trigger and its diff.
