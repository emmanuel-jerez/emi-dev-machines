@~/.agents/AGENTS.md

The import above holds the instructions every agent on this machine shares, Codex included. Everything below is Claude Code only.

# Monitoring

- **Visible updates:** In the user's session, give one or two lines of progress about every five minutes while working or waiting, including on each timer tick. Say what is running, how far it got and anything the user needs to do. Tool calls and subagent messages do not count. (Principle: true)
- **Background work:** To keep updates possible, run work that may exceed that interval in the background, including Bash commands and agents (`run_in_background: true`). Arm the timer before waiting. Completion notifications alone give no progress. (Principle: watch)
- **Subagents:** The parent owns visible updates. A subagent runs its work in the foreground (Bash timeout up to 600000 ms), sends no ticks and returns its result. Keep work that may exceed ten minutes in the user's session. (Principle: one-truth)
- **Timer:** Use Monitor (load with ToolSearch if deferred) with `timeout_ms: 1800000` to emit ticks at the visible update interval, including when waiting for work without a local process. Count expiry as a tick and re-arm while work continues. Only in dynamic `/loop` mode, ScheduleWakeup at the update interval may replace Monitor. This shorter interval overrides general fallback advice only for updates. Avoid extra completion polling. (Principle: watch)
- **Cleanup:** When monitoring ends, stop only your own watchers, timers and loops with TaskStop, the process ID, CronDelete or ScheduleWakeup as appropriate. Cancel the work itself only on request. Report the outcome and confirm cleanup. (Principle: cause)
