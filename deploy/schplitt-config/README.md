# Server configuration files

Compose mounts this directory read-only into the server container at
`/config` (`SCHPLITT_CONFIG` in `.env` names another one). Files here
must be readable for user 65532.

- `categories.json`: the categories new groups start with, if you want
  others than the default. Copy
  `server/crates/infrastructure/src/category_templates/default.json`,
  change it and set `CATEGORIES_FILE=/config/categories.json` in `.env`.
  Each category has a `key` (lowercase letters, digits and `_`), an
  `icon` from `api/category-icons.json` and its `names` per language
  code; a group gets them in its creator's language, else in English,
  else in the first one given. Existing groups keep theirs.
