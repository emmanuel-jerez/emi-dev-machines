# Writing for agents

- **Applies to:** `*.md`, `*.mdx`

## Writing rules

- **Audience:** Apply this guide to agent instructions, project skills, records, code comments and check messages. Keep imported text intact and write human documents, commit messages and pull requests for their readers. (Principle: know)
- **Search key:** Open a rule with a bold label in the words an agent would search for, so records and comments can quote it. (Principle: know)
- **First sentence:** Lead with what to do or avoid so the instruction is easy to find. (Principle: know)
- **One rule per bullet:** Give each new instruction its own labelled bullet on one line so lookup can print it whole. Keep details that only clarify that duty on the same bullet. (Principle: know)
- **Identifiers:** Give exact paths, names and labels so a search finds both guidance and code. Update them together. (Principle: know)
- **Scope:** State when the rule applies and link every exception, including those made by its check, so the reader can tell where it stops. (Principle: know)
- **Safe path:** Say what to do instead when forbidding something so an unfamiliar case has a way forward. (Principle: cause)
- **Reason:** Explain why in a clause so the rule guides the next case. (Principle: know)
- **Emphasis:** Reserve bold for structure and use ordinary capitalization so emphasis does not give one rule unintended priority. (Principle: know)
- **Names:** Use the project's glossary term consistently so a search finds every use. (Principle: one-truth)
- **History:** Leave introductions and stories out of guidance and project skills. Put incidents and rejected choices in the records so the current rule stands out. Keep the constitution's essay and record template sections. (Principle: less)
- **Rewording:** Compare every trigger, scope, duty and exception before and after a rewrite. Mark examples as examples, keep descriptions free of new duties and preserve the limits of prohibitions so meaning survives. (Principle: true)
- **Changed meaning:** Record a change to what a rule asks as a decision. Amend any decision it extends so the added duty is explicit. (Principle: true)
- **Splitting a rule:** Spell out the scope each new bullet inherits so no reference loses its meaning. (Principle: true)
- **Pointers:** Replace text with a pointer only where the destination covers it fully. Keep missing constraints locally so no instruction disappears. (Principle: true)
- **New claims:** Verify a fact a rewrite introduces against the code because the original wording provides no evidence for it. (Principle: know)
- **Citations:** Read each source record and carry its citation to every split part it governs, including rows and comments. Follow the project's citation boundaries for files shipped without their records. (Principle: true)
- **Existing text:** Apply these rules to bullets you edit. Leave unrelated wording alone, including when adding a tag alone, to keep changes easy to verify. (Principle: less)

## Changing a rule

- **Exceptions:** Point the original rule and each comment repeating it to the exception. Check for limits that became exceptions when split off, so both parts still agree. (Principle: one-truth)
- **Removing a rule:** Remove every copy, including clauses and comments that still allow reversed behaviour. Search the topic for the pattern and all docs and comments for the label and identifiers to find paraphrases. (Principle: one-truth)
- **Shared claims:** When changing a table row or its introductory claim, verify the claim across all rows against the underlying records, including dates, authorship and status, so the introduction cannot misattribute a decision. (Principle: true)
- **Universal claims:** Check all relevant code before saying “only” or “every”. Cover each caller or name the exceptions so readers know where they need to look further. (Principle: true)
- **Topic routing:** Give a new topic an `Applies to` line with paths or patterns in backticks and add it to the entry point's routing and relevant checks so agents can find it. (Principle: one-truth)
- **Attribution:** Keep shared source lines over only the parts they describe so moving a rule cannot credit it to a different request. (Principle: true)
- **Moving or renaming a rule:** Update every pointer to all parts it covered. Search guidance, plans and code comments for labels, paths, links and line numbers. Read prose and records by hand because a prefix can still resolve to just one part. (Principle: one-truth)
- **Moving code:** Look up records for the old path and update each applicable `Area` and topic's `Applies to` for the new location. Include rules that governed the code indirectly so the next lookup still finds them. (Principle: know)
- **Cross-file references:** Replace relative wording such as “below” with a link when moving a rule across files so its target stays clear. (Principle: one-truth)
