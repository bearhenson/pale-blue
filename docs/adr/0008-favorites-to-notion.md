# 0008. Send ♥ Favorites to Notion with the app's own Notion key

Date: 2026-12-20 · Status: Accepted

## Context
Scott keeps his favourite Pale Blue photos in a Notion database, "Pale Blue Favorites" (first filled by an AI assistant from the notes in Downloads › Pale Blue). Adding each new favorite through an assistant's Notion connector meant approving every write. He wanted every ♥ on the Mac to land there by itself. Photos come from Unsplash and from NASA's own sites.

## Decision
The Mac app calls Notion's API itself, with a Notion internal integration's key in `.env` as `NOTION_TOKEN`; Scott shared only that database with the integration. Each ♥ adds a row: title, photographer or source, Source (Unsplash or NASA), category, place, date added, link (with UTM for Unsplash) and Photo ID, and a page made from the Save button's note, sent as Markdown. The image is hotlinked from Unsplash or NASA, never uploaded. Before adding, the app looks the Photo ID up, so a photo is never added twice; IDs already sent are kept in `NotionSent`, and each launch sends any favorite not sent yet. Removing a ♥ leaves the row. The website doesn't do this.

## Consequences
- No approvals, no cost (Notion's API is free) and no Unsplash requests.
- Follows Unsplash's guidelines: images are hotlinked and every Unsplash link carries the UTM tags. If a photographer deletes a photo, its image disappears from the row; the credit and links stay.
- A new outside service and a new key in `.env`. The key can only reach what's shared with the integration.
- The database's ID is in the code, so this is for Scott's own copy of the app; without `NOTION_TOKEN` nothing happens. A public version would need its own setting.
- The page uses Notion's Markdown input (`Notion-Version: 2026-03-11`); if Notion changes it, rows stop being added (errors go to the log) until the code is updated, and the missed favorites are sent once it works again.
