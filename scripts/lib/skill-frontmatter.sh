# Shared YAML frontmatter description reader for skills/*/SKILL.md.
# Sourced by scripts/check.sh, scripts/watch-install.sh, and tests/test-install.sh
# so validation and prompt verification use one portable parser (D0065, D0066).
# Must stay portable across GNU (mawk/gawk), busybox, and BSD awk.

# Read a SKILL.md document from stdin, validate its YAML frontmatter
# `description:` scalar (plain, single-quoted, double-quoted, or `>-`, `>`,
# `|-`, `|` block scalar), enforce a Unicode character limit on the decoded
# scalar (default $SKILL_DESCRIPTION_MAX_CHARS), and print the
# Codex-normalized single-line description (Unicode White_Space collapsed to
# ASCII space and trimmed, matching Codex's Rust `split_whitespace`).
SKILL_DESCRIPTION_MAX_CHARS=1024

skill_description() {
  local max_chars="${1:-$SKILL_DESCRIPTION_MAX_CHARS}"

  LC_ALL=C awk -v max_chars="$max_chars" '
    function parse_single_quoted(raw,    i, n, c, out) {
      n = length(raw)
      out = ""
      for (i = 2; i <= n; i++) {
        c = substr(raw, i, 1)
        if (c == "\047") {
          if (i < n && substr(raw, i + 1, 1) == "\047") {
            out = out "\047"
            i++
          } else if (i == n) {
            return out
          } else {
            failed = 1
            exit 1
          }
        } else {
          out = out c
        }
      }
      failed = 1
      exit 1
    }
    function parse_double_quoted(raw,    i, n, c, nxt, out) {
      n = length(raw)
      out = ""
      for (i = 2; i <= n; i++) {
        c = substr(raw, i, 1)
        if (c == "\"") {
          if (i == n) return out
          failed = 1
          exit 1
        }
        if (c == "\\") {
          if (i == n) {
            failed = 1
            exit 1
          }
          i++
          nxt = substr(raw, i, 1)
          if (nxt == "\"") out = out "\""
          else if (nxt == "\\") out = out "\\"
          else if (nxt == "/") out = out "/"
          else if (nxt == "n") out = out "\n"
          else if (nxt == "r") out = out "\r"
          else if (nxt == "t") out = out "\t"
          else if (nxt == "b") out = out "\b"
          else if (nxt == "f") out = out "\f"
          else if (nxt == " ") out = out " "
          else {
            failed = 1
            exit 1
          }
        } else {
          out = out c
        }
      }
      failed = 1
      exit 1
    }
    function finish_block(    res, i, sep, blanks) {
      if (!has_block_content) {
        failed = 1
        exit 1
      }
      while (blk_count > 0 && blk_blank[blk_count]) blk_count--
      if (blk_count == 0) {
        failed = 1
        exit 1
      }
      res = ""
      if (block_style == ">" || block_style == ">-") {
        blanks = 0
        for (i = 1; i <= blk_count; i++) {
          if (blk_blank[i]) {
            blanks++
          } else {
            if (res != "") {
              if (blanks == 0) {
                res = res " "
              } else {
                for (sep = 1; sep <= blanks; sep++) res = res "\n"
              }
            }
            res = res blk_line[i]
            blanks = 0
          }
        }
        if (block_style == ">") res = res "\n"
      } else {
        for (i = 1; i <= blk_count; i++) {
          if (i > 1) res = res "\n"
          if (!blk_blank[i]) res = res blk_line[i]
        }
        if (block_style == "|") res = res "\n"
      }
      desc = res
      in_block = 0
    }
    {
      sub(/\r$/, "")
    }
    NR == 1 {
      if ($0 !~ /^---[[:space:]]*$/) {
        failed = 1
        exit 1
      }
      in_fm = 1
      next
    }
    in_fm && /^---[[:space:]]*$/ {
      if (in_block) finish_block()
      closed = 1
      exit 0
    }
    in_fm && in_block {
      if ($0 == "") {
        if (!has_block_content) {
          failed = 1
          exit 1
        }
        blk_count++
        blk_blank[blk_count] = 1
        blk_line[blk_count] = ""
        next
      }
      if ($0 ~ /^[[:space:]]+$/) {
        failed = 1
        exit 1
      }
      if ($0 ~ /^ *\t/) {
        failed = 1
        exit 1
      }
      if ($0 !~ /^ /) {
        finish_block()
      } else {
        match($0, /^ +/)
        lead = RLENGTH
        if (!has_block_content) {
          block_indent = lead
          has_block_content = 1
        } else if (lead < block_indent) {
          failed = 1
          exit 1
        }
        if ((block_style == ">" || block_style == ">-") && lead > block_indent) {
          failed = 1
          exit 1
        }
        blk_count++
        blk_blank[blk_count] = 0
        blk_line[blk_count] = substr($0, block_indent + 1)
        next
      }
    }
    in_fm && expect_no_continuation {
      if ($0 ~ /^[[:space:]]*$/) next
      if ($0 ~ /^[[:space:]]+/) {
        failed = 1
        exit 1
      }
      expect_no_continuation = 0
    }
    in_fm && /^description:([[:space:]]+|$)/ {
      if (seen_desc) {
        failed = 1
        exit 1
      }
      seen_desc = 1
      val = $0
      sub(/^description:[[:space:]]*/, "", val)
      sub(/[[:space:]]+$/, "", val)
      if (val == "") {
        failed = 1
        exit 1
      }
      if (val == ">-" || val == ">" || val == "|-" || val == "|") {
        in_block = 1
        block_style = val
        block_indent = 0
        has_block_content = 0
        blk_count = 0
        next
      }
      first = substr(val, 1, 1)
      if (first == "\047") {
        desc = parse_single_quoted(val)
        expect_no_continuation = 1
        next
      }
      if (first == "\"") {
        desc = parse_double_quoted(val)
        expect_no_continuation = 1
        next
      }
      if (index(">|&*!%@`#[]{}-?:", first) > 0 || val ~ /[[:space:]]#/) {
        failed = 1
        exit 1
      }
      desc = val
      expect_no_continuation = 1
      next
    }
    END {
      if (failed || !closed || !seen_desc) exit 1
      raw = desc
      gsub(/[\200-\277]/, "", raw)
      chars = length(raw)
      if (chars == 0 || chars > max_chars) exit 1
      collapsed = desc
      gsub(/\302[\205\240]|\341\232\200|\342\200[\200-\212\250\251\257]|\342\201\237|\343\200\200/, " ", collapsed)
      gsub(/[[:space:]]+/, " ", collapsed)
      sub(/^ /, "", collapsed)
      sub(/ $/, "", collapsed)
      if (collapsed == "") exit 1
      printf "%s\n", collapsed
    }
  '
}
