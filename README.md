# Topic List Attachments

Adds an `attachments` field to topic list items (`/latest.json`, `/tag/…json`, `/tags/intersection/…json`, …) for topics tagged with one of `topic_list_attachments_tags` (default `file`). Each entry describes a non-image upload referenced by the topic's first post:

```json
{ "short_url": "upload://wINvUcQFMxlWVz20vEfn0geVSPw.pdf", "original_filename": "Rules.pdf", "extension": "pdf", "filesize": 29150000 }
```

The data comes from the post's upload references, loaded for the whole list in two queries, so a page can link straight to files without fetching each topic. Other topics are serialized unchanged.

Settings: `topic_list_attachments_enabled`, `topic_list_attachments_tags`.
