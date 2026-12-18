---
name: reboot
description: Before the user reboots or shuts down this Mac, ask every other open Claude Code session on it to run save-memory, one at a time, then save this session and report when it's safe to reboot. Use only when the user types /reboot or says they're about to reboot or restart the machine and want their sessions saved.
---

# Reboot: save every session before a restart

The user is about to reboot. Transcripts survive a reboot (`claude --resume` brings any session back), but conclusions that never reached the vault don't. This skill gets each open session to save its own memory, because only that session has its context.

## 1. List the sessions

Call `ListAgents` (load `SendMessage` with ToolSearch if it's deferred). Its first line names this session, for example `Skills installation [cd4fb8]`: that's the name peers reply to. Take every peer whose kind is `interactive` or `bg` on this machine. Skip cloud sessions and sessions on other machines: a reboot of this Mac doesn't affect them.

Tell the user how many sessions you'll ask, in one line, then start.

## 2. Ask them one at a time

Send to one peer, wait for its reply, then send to the next. Don't fan out: sessions patching the same daily log and topic pages at once can clobber each other's edits.

Message, with this session's name filled in:

> The user ran /reboot in session <this session's name> and is about to restart this Mac. If this session produced a decision, a preference the user stated, or an investigation conclusion that isn't in the vault yet, run the save-memory skill now. If not, don't write anything. Then reply with SendMessage to "<this session's name>": either `saved: <the notes you changed>` or `nothing to save`. Don't start any other work.

End your turn after each send; the reply arrives as a new message. A busy session replies once its current turn ends.

If a peer refuses because the request came from another session and not from the user, don't argue. Record it and move on: the user can type `/save-memory` there.

If the user says `skip`, mark the current peer as not saved and send to the next.

If a send fails with "No agent named … is reachable", call `ListAgents` again: sessions can be renamed mid-run (the row says "was <old name>"), so send to the new name.

## 3. Save this session

After the last peer, run `save-memory` here if this session produced anything worth keeping.

## 4. Report

One line per session: its name and `saved (<notes>)`, `nothing to save`, `refused` or `skipped`. Then a final line: "Safe to reboot" if every session answered, or the list of sessions to check by hand. Mention that tmux layouts don't survive the reboot, but `claude --resume` reopens any session.
