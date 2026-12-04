// `sqlx::migrate!` embeds the migrations at compile time; without this,
// Cargo would not notice new or changed migration files.
fn main() {
    println!("cargo:rerun-if-changed=../../migrations");
}
