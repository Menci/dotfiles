---
name: reading-antigravity-session
description: Use when reading Antigravity CLI/App/IDE session transcripts by UUID, workspace, keyword, or recent activity. Covers locating sessions, compact vs full JSONL transcripts, compaction checkpoints, interrupts and queued steers, background tasks, and subagent transcripts.
---

Antigravity writes each conversation as a paired JSONL transcript (`transcript.jsonl` + `transcript_full.jsonl`) alongside a SQLite summary index and per-session state directory. Start with `transcript.jsonl`, map checkpoints and step gaps before reading linearly, and expand only targeted lines from `transcript_full.jsonl`.

## Locate the session

`<appDataDir>` defaults to `~/.gemini/antigravity-cli` for Antigravity CLI (`agy`, exposed as `$ANTIGRAVITY_APP_DATA_DIR` inside an Antigravity shell) and `~/.gemini/antigravity` for Antigravity IDE/App. Check both when the surface is unknown.

Query `<appDataDir>/conversation_summaries.db` read-only first (`-batch -noheader -list -separator $'\t'` avoids `~/.sqliterc` formatting breaking pipes):

```sh
APP_DIR="${ANTIGRAVITY_APP_DATA_DIR:-$HOME/.gemini/antigravity-cli}"
DB="$APP_DIR/conversation_summaries.db"
sqlite3 -batch -noheader -list -separator $'\t' "file:$DB?mode=ro" "
  SELECT conversation_id, title, step_count, last_modified_time,
         status, workspace_uris, parent_conversation_id, agent_name
  FROM conversation_summaries
  WHERE conversation_id = '<uuid>';"
```

Recent top-level sessions for a workspace (exact path or nested worktree/subdir, excluding subagents):

```sh
sqlite3 -batch -noheader -list -separator $'\t' "file:$DB?mode=ro" "
  SELECT s.last_modified_time, s.conversation_id, s.step_count, s.title
  FROM conversation_summaries s
  WHERE s.parent_conversation_id = ''
    AND EXISTS (
      SELECT 1 FROM json_each(s.workspace_uris) w
      WHERE w.value = 'file:///abs/path' OR w.value LIKE 'file:///abs/path/%'
    )
  ORDER BY s.last_modified_time DESC LIMIT 20;"
```

Keyword search scoped to a workspace (reliable across live sessions and cleared history):

```sh
sqlite3 -batch -noheader -list "file:$DB?mode=ro" "
  SELECT s.conversation_id
  FROM conversation_summaries s
  WHERE s.parent_conversation_id = ''
    AND EXISTS (
      SELECT 1 FROM json_each(s.workspace_uris) w
      WHERE w.value = 'file:///abs/path' OR w.value LIKE 'file:///abs/path/%'
    )
  ORDER BY s.last_modified_time DESC;" \
| while read -r cid; do
    f="$APP_DIR/brain/$cid/.system_generated/logs/transcript.jsonl"
    [ -f "$f" ] && grep -qi "<keyword>" "$f" && echo "$cid"
  done
```

Index caveats:

- `conversation_summaries.step_count` and `last_modified_time` can lag behind the live/latest transcript on disk. Verify the actual line count and tail of `transcript.jsonl`.
- `conversations_fts` (FTS5 over `title`, `workspace`, `project`, `user_body`, `agent_body`) is fast for broad lookup, **but omits active/unflushed sessions and leaves `user_body` blank for older chunks whose raw SQLite payloads were cleared** (`status = 5` in `conversations/<uuid>.db`). Prefer the workspace-scoped `transcript.jsonl` grep above when completeness matters.
- `<appDataDir>/history.jsonl` (`{display, timestamp, workspace, conversationId}`) logs submitted CLI prompts, **but omits `conversationId` on the first prompt of every new conversation** (so single-turn sessions never carry a `conversationId` there).

## Session directory layout

Under `<appDataDir>/brain/<uuid>/`:

- `.system_generated/logs/transcript.jsonl` — compact JSONL. Start here; long fields are truncated and named in `truncated_fields`.
- `.system_generated/logs/transcript_full.jsonl` — full JSONL with **1-to-1 line alignment** to `transcript.jsonl`. When line `N` has `truncated_fields`, expand only that line: `sed -n 'Np' transcript_full.jsonl | jq`.
- `.system_generated/steps/<step_index>/output.txt` — spilled full tool output when even `transcript_full.jsonl` truncates a large result (`You can find the full output in a file at ...`).
- `.system_generated/tasks/task-<step_index>.log` — full log for a backgrounded command.
- `.system_generated/subagents/<child-uuid>.json` — direct subagent registry (`conversationId`, `subagentDescriptor.{typeName,role}`, `state`, `spawnStepIndex`, `workspaceUris`).
- `.system_generated/messages/<msg-uuid>.json` — raw async/queued messages (background task completions, subagent replies, and queued user steers with `sender: "user"`).
- Artifacts, `scratch/`, and `.user_uploaded/` directly under `brain/<uuid>/`.

Ignore `.system_generated/logs/chunks/` — those are fixed-byte splits of the JSONL files that cut mid-line. Skip `<appDataDir>/conversations/<uuid>.db` (protobuf-backed SQLite `steps` table) unless recovering a canceled step omitted from JSONL.

## Record shape and `step_index` gaps

Each JSONL line has `{ step_index, source, type, status, created_at }` (UTC RFC 3339) plus type-specific fields (`content`, `thinking`, `tool_calls`, `model`, `input_tokens`, `cache_read_tokens`, `output_tokens`, `error`, `truncated_fields`).

Canceled/interrupted steps are **omitted** from both `transcript.jsonl` and `transcript_full.jsonl`, leaving `step_index` gaps. After any gap, 1-based line number no longer equals `step_index + 1`. Always keep references as `{ line, step_index, field }` (`line` for `sed -n 'Np'`, `step_index` for `steps/<idx>/output.txt`, `tasks/task-<idx>.log`, and DB lookups).

Top-level `type` values:

- `USER_INPUT` (`source: "USER_EXPLICIT"`): user message wrapped in `<USER_REQUEST>...</USER_REQUEST>`, followed by `<ADDITIONAL_METADATA>` (local timestamp, `@[ITEM]` mentions, injected `<SKILL>` text for slash commands) and optional `<USER_SETTINGS_CHANGE>`. Extract `<USER_REQUEST>` for user-authored intent; ignore injected skill/metadata boilerplate.
- `PLANNER_RESPONSE` (`source: "MODEL"`): assistant text (`content`), optional `thinking`, optional `tool_calls: [{ name, args }]`, `model`, and token counts.
  - **Check `status == "DONE"`**: a timed-out or failed `PLANNER_RESPONSE` (`status: "ERROR"`) can already contain partial `content` and `tool_calls`, **none of which executed** (0 following `GENERIC` steps; followed by `ERROR_MESSAGE` and a retry).
- `GENERIC` (`source: "MODEL"`): tool execution results. After a `DONE` `PLANNER_RESPONSE` with `N` `tool_calls`, the immediately following `N` `GENERIC` lines map **1-to-1 positionally** (`tool_calls[k]` → `k`-th `GENERIC`).
  - `status: "DONE"` — finished synchronously.
  - `status: "ERROR"` — tool failed (`error` + `content`).
  - `status: "RUNNING"` — backgrounded (`task id: <cid>/task-<step_index>`). **It stays `RUNNING` permanently in the JSONL**; its actual exit code and output arrive later in a `SYSTEM_MESSAGE` with `sender=<cid>/task-<step_index>` and in `.system_generated/tasks/task-<step_index>.log`.
- `CHECKPOINT` (`source: "SYSTEM"`): compaction continuation summary (`# Resuming from a compaction`, `# User Requests`, progress/findings/next steps, `# Subagents`). Always truncated in `transcript.jsonl` — read its line from `transcript_full.jsonl`.
- `SYSTEM_MESSAGE` (`source: "SYSTEM"`): carries three distinct payloads inside `<SYSTEM_MESSAGE>...</SYSTEM_MESSAGE>`:
  1. `Reminder: work efficiently...` — periodic prompt reminder; skip.
  2. `[Message] ... sender=<cid>/task-<step_index> ...` — background task completion result.
  3. `[Message] ... sender=<child-uuid> ...` — subagent report back to the parent.
- `ERROR_MESSAGE` (`source: "SYSTEM"`): API/stream failure (`error`), paired with a failed turn or retry.

## Compaction (`CHECKPOINT`)

Automatic compaction and `/compact` append a `CHECKPOINT` record without deleting earlier JSONL lines. Model-visible context resets at the checkpoint (`cache_read_tokens` drops to `0` on the next `PLANNER_RESPONSE`).

- **Current carried-forward state**: locate the last `CHECKPOINT` line, read its full `content` from `transcript_full.jsonl`, then read all turns after it.
- **Full history / exact evidence**: read the raw pre-checkpoint lines directly; checkpoints compress details and later user turns override earlier checkpoints.

## Interrupts, queued steers, and forks

- **Queued steer** (`queuedMessages: "queue"`): a message sent mid-turn is staged in `.system_generated/messages/<uuid>.json` (`sender: "user"`) and dequeued as a normal `USER_INPUT` right after the current tool batch's `GENERIC` steps, with **no `step_index` gap**. Its `created_at` keeps the original queue time, so timestamps can jump backward relative to preceding `GENERIC` steps. Preserve file order / `step_index`; never sort by `created_at`.
- **Interrupt / cancel** (`Esc` or `queuedMessages: "send-immediately"`): aborts an in-flight `PLANNER_RESPONSE` and omits it from the JSONL files, leaving a `step_index` gap right before the interrupting `USER_INPUT`. If you specifically need the discarded partial draft, inspect the skipped `idx` row in `<appDataDir>/conversations/<uuid>.db` (`SELECT status, step_payload FROM steps WHERE idx = <step_index>`).
- **Fork** (`/fork`): clones history into a new independent `<uuid>`. Check `conversation_summaries` for sibling sessions in the same workspace when multiple branches exist.

## Subagents

Locate child conversations via any of:

1. `conversation_summaries.db`:
   ```sh
   sqlite3 -batch -noheader -list -separator $'\t' "file:$DB?mode=ro" "
     SELECT conversation_id, agent_name, step_count, nesting_depth, status
     FROM conversation_summaries
     WHERE parent_conversation_id = '<parent-uuid>'
     ORDER BY last_modified_time;"
   ```
2. Parent's `.system_generated/subagents/*.json` (includes `subagentDescriptor.role` and `spawnStepIndex`).
3. `grep -n '"invoke_subagent"' transcript.jsonl` — the matching positional `GENERIC` step returns JSON with `conversationId` and `logAbsoluteUri`.

Each subagent has its own directory at `<appDataDir>/brain/<child-uuid>/.system_generated/logs/transcript.jsonl` (and `transcript_full.jsonl`). Unlike interactive sessions, a subagent starts at `step_index: 0` with `type: "SYSTEM_MESSAGE"` (its assigned prompt) rather than `USER_INPUT`, and reports back via `send_message` (delivered to the parent as a `SYSTEM_MESSAGE` with `sender=<child-uuid>`). Subagents can spawn nested subagents (`nesting_depth > 1`); recurse identically.

## Reading strategy

1. Map the session skeleton from `transcript.jsonl` first — user requests, checkpoints, errors, subagent/task messages, and `step_index` shifts (visible whenever `line - step_index` changes):
   ```sh
   jq -rn 'inputs |
     (if .type == "USER_INPUT" then ((.content | capture("<USER_REQUEST>\\n(?<body>[\\s\\S]*?)\\n</USER_REQUEST>")?.body // .content) | gsub("\n"; " "))[:140]
      elif .type == "CHECKPOINT" then "CHECKPOINT (read full line)"
      elif .type == "ERROR_MESSAGE" then .error
      elif .type == "PLANNER_RESPONSE" and .status != "DONE" then (.error // .status)
      elif .type == "SYSTEM_MESSAGE" then ((.content | split("\n<SYSTEM_MESSAGE>\n")[1] // .content) | gsub("\n"; " "))[:100]
      else empty end) as $body |
     [input_line_number, .step_index, .type, .status, $body] | @tsv' \
     "$APP_DIR/brain/<uuid>/.system_generated/logs/transcript.jsonl" \
     | grep -v 'Reminder: work efficiently'
   ```
2. Read the latest `CHECKPOINT` from `transcript_full.jsonl` plus all `USER_INPUT` and `DONE` `PLANNER_RESPONSE` turns after it before scanning earlier segments.
3. **Read closely**: `<USER_REQUEST>` text, `DONE` `PLANNER_RESPONSE.content`, subagent `SYSTEM_MESSAGE` reports, and `CHECKPOINT` summaries.
4. **Skim and expand on demand**: `PLANNER_RESPONSE.tool_calls`, `GENERIC.content`, `thinking`, and background task outputs. Expand truncated lines via `sed -n 'Np' transcript_full.jsonl | jq`, spilled tool outputs via `.system_generated/steps/<step_index>/output.txt`, and background logs via `.system_generated/tasks/task-<step_index>.log`.
5. **Long sessions drift**: for "what was decided", scan `USER_INPUT` and `DONE` `PLANNER_RESPONSE` from the **end** backward so later corrections override earlier plans. Verify decisive claims against actual tool results, artifacts, or live workspace state.
