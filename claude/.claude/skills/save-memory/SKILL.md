---
name: save-memory
description: Save what this session decided or learned to the Obsidian memory vault (ai-memory/). Use when the user types /save-memory, says "save this", "remember this", "write this to memory", or at the end of a session that produced a decision, a durable preference, or a non-trivial investigation conclusion.
---

# Save session memory to the vault

The vault is `~/Obsidian`. Memory lives in `ai-memory/` and is accessed only through the `obsidian_*` MCP tools.

## 1. Decide what is worth saving

Save:
- A decision and its reason ("chose X over Y because Z").
- A durable preference or constraint the user stated.
- The conclusion of a non-trivial investigation (debugging, research, config), including the gotcha that would cost time next time.
- Anything the user explicitly asked you to remember.

Don't save routine command output, one-off answers, or anything the user hasn't confirmed matters beyond this session. If you're unsure, list the candidates and ask.

Don't claim you saved something until the write tool call has succeeded. Saying it is not doing it.

## 2. Find where it goes

1. Read `ai-memory/index.md` and pick the topic page under `ai-memory/topics/` that owns the subject.
2. If no page fits and the subject will recur, propose a new topic page (name and one-line scope) and create it after the user agrees. A one-off goes in the log only.

## 3. Write it (three places)

1. **Log** (`ai-memory/log/YYYY-MM-DD.md`, today's date): append a section with `obsidian_append_to_note`. If the file doesn't exist, create it with frontmatter:
   ```markdown
   ---
   tags: [<topic tags>]
   created: YYYY-MM-DD
   ---
   ```
   Section shape: `## <Subject> (<decision|investigation|update>)`, then `### Summary` (1–2 sentences) and `### Detail`.
2. **Topic page**: update it in place. Change **Current state** bullets (with "as of YYYY-MM-DD"), add to **Decisions** with the reason and a `[[ai-memory/log/YYYY-MM-DD]]` link, add or close **Open items**, and add a **History** line. Set frontmatter `updated:` to today. Use `obsidian_patch_note` on headings; for frontmatter use `obsidian_manage_frontmatter` (frontmatter-targeted `patch_note` is broken against REST API plugin 5.x).
3. **`ai-memory/context.md`**: only if a durable preference, standing constraint, or the one-line status of an active topic changed. Edit the section in place; never append a long block there.

Add tags with `obsidian_manage_tags`, reusing existing tags (`obsidian_list_tags`).

If a new topic page was created, add one line for it to `ai-memory/index.md` under the right group.

## 4. Report

Tell the user, in a few lines, exactly which notes changed and what each now says. If something couldn't be written, say so.
