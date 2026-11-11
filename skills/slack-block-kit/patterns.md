# Block Kit Patterns

Starting points for common layouts. Each one passed `blocks.validate` on
2026-10-14 (messages through `blocks`, views through `view`). Replace the
example IDs, URLs, and timestamps, keep the structure, and validate again after
editing. User IDs such as `U0123ABCD` are placeholders.

## Alert with a destructive action

A message for something that went wrong and may need action. The header states
the problem. The fallback `text` repeats the whole message in plain sentences,
because screen readers and mobile notifications read only `text`. The link button needs no confirmation;
the rollback is `danger` and asks for confirmation. Metadata sits in the
`context` footer.

```json
{
  "text": "Deploy failed on prod-3: health checks failed after checkout-api release v2.14.0 (/healthz returned 503). Checkout is serving the previous version, with no customer impact so far. Started Oct 20 at 10:00 AM ET. View the logs or roll back to v2.13.2.",
  "blocks": [
    {
      "type": "header",
      "text": { "type": "plain_text", "text": "Deploy failed on prod-3" }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Health checks failed after release `v2.14.0`.* Checkout is serving the previous version; no customer impact so far."
      }
    },
    {
      "type": "section",
      "fields": [
        { "type": "mrkdwn", "text": "*Service*\ncheckout-api" },
        { "type": "mrkdwn", "text": "*Failed check*\n/healthz returned 503" },
        { "type": "mrkdwn", "text": "*Started*\n<!date^1792504800^{date_short_pretty} at {time}|Oct 20, 10:00 AM ET>" },
        { "type": "mrkdwn", "text": "*Owner*\n<@U0123ABCD>" }
      ]
    },
    {
      "type": "actions",
      "block_id": "deploy_failed_actions",
      "elements": [
        {
          "type": "button",
          "action_id": "view_logs",
          "text": { "type": "plain_text", "text": "View Logs" },
          "url": "https://example.com/deploys/2140/logs"
        },
        {
          "type": "button",
          "action_id": "roll_back",
          "style": "danger",
          "text": { "type": "plain_text", "text": "Roll Back" },
          "value": "deploy_2140",
          "confirm": {
            "title": { "type": "plain_text", "text": "Roll back prod-3?" },
            "text": { "type": "plain_text", "text": "This restores v2.13.2 on all prod-3 hosts." },
            "confirm": { "type": "plain_text", "text": "Roll Back" },
            "deny": { "type": "plain_text", "text": "Cancel" },
            "style": "danger"
          }
        }
      ]
    },
    {
      "type": "context",
      "elements": [
        { "type": "mrkdwn", "text": "Deploy bot · <https://example.com/runbooks/deploys|Runbook>" }
      ]
    }
  ]
}
```

## Approval request, before and after

Lead with who asked for what. One `primary` button; rarer actions go in the
overflow menu.

```json
{
  "text": "<@U0456EFGH> requested $1,200 for conference travel to NYC, Nov 3 to 5, from the Marketing events budget. Approve or decline it in this message.",
  "blocks": [
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*<@U0456EFGH> requested $1,200 for conference travel*\nNYC, Nov 3 to 5 · Budget: Marketing events"
      }
    },
    {
      "type": "actions",
      "block_id": "travel_request_4471",
      "elements": [
        {
          "type": "button",
          "action_id": "approve_request",
          "style": "primary",
          "text": { "type": "plain_text", "text": "Approve" },
          "value": "request_4471"
        },
        {
          "type": "button",
          "action_id": "decline_request",
          "text": { "type": "plain_text", "text": "Decline" },
          "value": "request_4471"
        },
        {
          "type": "overflow",
          "action_id": "request_more",
          "options": [
            { "text": { "type": "plain_text", "text": "Ask a question" }, "value": "ask" },
            { "text": { "type": "plain_text", "text": "Reassign approver" }, "value": "reassign" }
          ]
        }
      ]
    }
  ]
}
```

After someone acts, update the message with `chat.update`: drop the
`actions` block, keep the request, and record the outcome in `context` so no
stale buttons remain.

```json
[
  {
    "type": "section",
    "text": {
      "type": "mrkdwn",
      "text": "*<@U0456EFGH> requested $1,200 for conference travel*\nNYC, Nov 3 to 5 · Budget: Marketing events"
    }
  },
  {
    "type": "context",
    "elements": [
      { "type": "mrkdwn", "text": ":white_check_mark: Approved by <@U0123ABCD> · <!date^1792504800^{date_short_pretty} at {time}|Oct 20, 10:00 AM ET>" }
    ]
  }
]
```

## Digest with a table

A recurring summary: the takeaway in a sentence first, then the table, then
the source. Tables work in messages and Home tabs only, not modals. Use
`raw_number` cells for numbers, with a numeric `value` and a display `text`, and
right-align them. In a `data_table`, a column of only `raw_number` cells also
sorts numerically.

```json
{
  "text": "Weekly store summary for Oct 12 to 18: revenue rose 8% to $48,210, led by the Hydrating Serum restock (412 orders, $16,480), then Night Cream (268 orders, $10,720). Refund rate held at 1.9%.",
  "blocks": [
    {
      "type": "header",
      "text": { "type": "plain_text", "text": "Weekly store summary: Oct 12 to 18" }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Revenue rose 8% to $48,210*, led by the Hydrating Serum restock. Refund rate held at 1.9%."
      }
    },
    {
      "type": "table",
      "column_settings": [{ "is_wrapped": true }, { "align": "right" }, { "align": "right" }],
      "rows": [
        [
          { "type": "raw_text", "text": "Product" },
          { "type": "raw_text", "text": "Orders" },
          { "type": "raw_text", "text": "Revenue" }
        ],
        [
          { "type": "raw_text", "text": "Hydrating Serum" },
          { "type": "raw_number", "value": 412, "text": "412" },
          { "type": "raw_number", "value": 16480, "text": "$16,480" }
        ],
        [
          { "type": "raw_text", "text": "Night Cream" },
          { "type": "raw_number", "value": 268, "text": "268" },
          { "type": "raw_number", "value": 10720, "text": "$10,720" }
        ]
      ]
    },
    {
      "type": "context",
      "elements": [
        { "type": "mrkdwn", "text": "Source: Shopify · Generated Mon Oct 19, 9:00 AM ET · <https://example.com/reports/weekly|Full report>" }
      ]
    }
  ]
}
```

## Modal form

Submit is the primary action, so the form adds no `primary` button of its own.
Every input has a label; the hint explains what a good answer contains. The
`alert` block works only in modals, and `url_text_input` works only in modals.

```json
{
  "type": "modal",
  "callback_id": "report_issue",
  "title": { "type": "plain_text", "text": "Report an issue" },
  "submit": { "type": "plain_text", "text": "Create Ticket" },
  "close": { "type": "plain_text", "text": "Cancel" },
  "blocks": [
    {
      "type": "alert",
      "text": { "type": "plain_text", "text": "Creating a ticket pages the on-call engineer for Sev 1." },
      "level": "warning"
    },
    {
      "type": "input",
      "block_id": "severity",
      "label": { "type": "plain_text", "text": "Severity" },
      "element": {
        "type": "static_select",
        "action_id": "severity_select",
        "placeholder": { "type": "plain_text", "text": "Choose how bad it is" },
        "options": [
          { "text": { "type": "plain_text", "text": "Sev 1: customers blocked" }, "value": "sev1" },
          { "text": { "type": "plain_text", "text": "Sev 2: degraded" }, "value": "sev2" },
          { "text": { "type": "plain_text", "text": "Sev 3: minor" }, "value": "sev3" }
        ]
      }
    },
    {
      "type": "input",
      "block_id": "summary",
      "label": { "type": "plain_text", "text": "What happened?" },
      "hint": { "type": "plain_text", "text": "Include what you expected and what you saw." },
      "element": {
        "type": "plain_text_input",
        "action_id": "summary_input",
        "multiline": true,
        "max_length": 2000
      }
    },
    {
      "type": "input",
      "block_id": "link",
      "optional": true,
      "label": { "type": "plain_text", "text": "Link to an example" },
      "element": { "type": "url_text_input", "action_id": "link_input" }
    }
  ]
}
```

## Home tab

The most important item, with its action, goes first. Counts sit in fields,
and settings and help hide in an overflow menu.

```json
{
  "type": "home",
  "blocks": [
    {
      "type": "header",
      "text": { "type": "plain_text", "text": "Your requests" }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*2 requests need your approval*, the oldest from Oct 16."
      },
      "accessory": {
        "type": "button",
        "action_id": "open_queue",
        "style": "primary",
        "text": { "type": "plain_text", "text": "Review Requests" }
      }
    },
    { "type": "divider" },
    {
      "type": "section",
      "fields": [
        { "type": "mrkdwn", "text": "*Open*\n5" },
        { "type": "mrkdwn", "text": "*Approved this month*\n18" }
      ]
    },
    {
      "type": "actions",
      "elements": [
        {
          "type": "button",
          "action_id": "new_request",
          "text": { "type": "plain_text", "text": "New Request" }
        },
        {
          "type": "overflow",
          "action_id": "home_more",
          "options": [
            { "text": { "type": "plain_text", "text": "Notification settings" }, "value": "settings" },
            { "text": { "type": "plain_text", "text": "Help" }, "value": "help" }
          ]
        }
      ]
    },
    {
      "type": "context",
      "elements": [
        { "type": "mrkdwn", "text": "Updated when a request changes · <https://example.com/help|How approvals work>" }
      ]
    }
  ]
}
```

## Agent reply

LLM output that is already Markdown goes in a `markdown` block, sources and an
AI disclaimer go in `context`, and `feedback_buttons` sit in a
`context_actions` block at the end. All three of these work only in messages.
For multi-step work, show progress with `plan` and `task_card` blocks, or
`task_update` chunks when streaming, before the final answer.

```json
{
  "text": "Refunds rose 14% last week, mostly from one batch of damaged Night Cream shipments: 38 of 52 refund notes mention a broken pump, and all 38 orders shipped from the Reno warehouse on Oct 13 or 14. Refunds outside that batch were flat. Next step: ask the Reno team to check the Oct 13 to 14 packing run. AI-generated; check before acting.",
  "blocks": [
    {
      "type": "markdown",
      "text": "**Refunds rose 14% last week**, mostly from one batch of damaged Night Cream shipments.\n\n- 38 of 52 refund notes mention a broken pump\n- All 38 orders shipped from the Reno warehouse on Oct 13 or 14\n- Refunds outside that batch were flat\n\nNext step: ask the Reno team to check the Oct 13 to 14 packing run."
    },
    {
      "type": "context",
      "elements": [
        { "type": "mrkdwn", "text": "Sources: <https://example.com/refunds|Refund log> · <https://example.com/shipments|Shipment records> · AI-generated, check before acting" }
      ]
    },
    {
      "type": "context_actions",
      "elements": [
        {
          "type": "feedback_buttons",
          "action_id": "answer_feedback",
          "positive_button": {
            "text": { "type": "plain_text", "text": "Helpful" },
            "value": "helpful",
            "accessibility_label": "Mark this answer as helpful"
          },
          "negative_button": {
            "text": { "type": "plain_text", "text": "Not helpful" },
            "value": "not_helpful",
            "accessibility_label": "Mark this answer as not helpful"
          }
        }
      ]
    }
  ]
}
```
