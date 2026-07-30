# Lorem Style File Format

## File extension

`.loremstyle`

## Encoding

UTF-8 JSON.

## Version 1 schema

```json
{
  "formatVersion": 1,
  "id": "4A3D6827-EC30-4F48-9B40-C649551858D3",
  "name": "Studio Placeholder",
  "description": "Neutral copy for product interface mock-ups.",
  "sentences": [
    "A clear description helps people understand what happens next.",
    "This space can be used to preview supporting product copy.",
    "Relevant information appears here when it becomes available."
  ]
}
```

## Validation

An imported file is valid when:

- `formatVersion` is supported
- `id` is a valid UUID
- `name` is not empty after trimming
- `sentences` contains at least one item
- Every sentence contains visible characters
- File size is within a conservative limit

Recommended initial file size limit: 1 MB.

## Identifier collisions

When an imported identifier already exists:

- Generate a new identifier
- Preserve the imported name
- Add a numeric suffix only if the name also collides

## Bundled files

Bundled styles may use the same schema but are shipped as app resources and marked as bundled after loading.

The `.example.json` files in the kit's `Resources/Styles/` folder are format references. Ship the bundled styles as app resources named per `Docs/ARCHITECTURE.md` (`classic-lorem.json`, `plain-english.json`), using these files as their starting content.
