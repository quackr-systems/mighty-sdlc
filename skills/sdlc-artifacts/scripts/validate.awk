function error(message) { print "FAIL: " message; failed = 1 }
function trim(value) { sub(/^[ \t]+/, "", value); sub(/[ \t]+$/, "", value); return value }
function valid_value(value, rule) {
    if (rule == "text") return value ~ /[^ \t]/
    if (rule == "date") return value ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/
    if (index(value, ",")) return 0
    return index("," rule ",", "," value ",") > 0
}
function refs(body, prefix, item,    n, ref, scan, matched, nextpos) {
    scan = body; n = 0
    while (match(scan, "(^|[^[:alnum:]_])" prefix "-[0-9][0-9][0-9]([^[:alnum:]_]|$)")) {
        matched = substr(scan, RSTART, RLENGTH); nextpos = RSTART + RLENGTH
        match(matched, prefix "-[0-9][0-9][0-9]")
        ref = substr(matched, RSTART, RLENGTH); n++
        if (!(ref in ids)) error(item " references undefined " ref)
        scan = substr(scan, nextpos)
    }
    if (!n) error(item " missing " prefix " reference")
}
BEGIN { kind = ENVIRON["SDLC_KIND"]; file = ENVIRON["SDLC_PATH"] }
NR == FNR {
    if ($1 == "*" && $2 == "filename") filename_rule = $3
    if ($1 != kind) next
    known = 1
    if ($2 == "folder") folder = $3
    else if ($2 == "title") title_rule = $3
    else if ($2 == "title-exclude") title_exclude = $3
    else if ($2 == "heading") required_heading[++heading_count] = $3
    else if ($2 == "header" || $2 == "plain-header" || $2 == "optional-header") { header[++header_count] = $3; header_rule[$3] = $4; header_plain[$3] = ($2 == "plain-header"); header_optional[$3] = ($2 == "optional-header") }
    else if ($2 == "header-pattern") header_pattern[$3] = $4
    else if ($2 == "optional-prefix") { optional[++optional_count] = $3; optional_pattern[$3] = $4 }
    else if ($2 == "frontmatter") { front[++front_count] = $3; front_rule[$3] = $4 }
    else if ($2 == "id") { prefix[++prefix_count] = $3; if ($4 == "required") required_id[$3] = 1 }
    next
}
{
    line = $0
    sub(/\r$/, "", line)
    if (FNR == 1 && line == "---") { frontmatter = 1; next }
    if (frontmatter) {
        if (line == "---") { frontmatter = 0; next }
        for (i = 1; i <= front_count; i++) {
            key = front[i] ":"
            if (index(line, key) == 1) front_value[front[i]] = trim(substr(line, length(key) + 1))
        }
        next
    }
    stripped = line
    sub(/^[ \t]*/, "", stripped)
    if (match(stripped, /^(```+|~~~+)/)) {
        marker = substr(stripped, RSTART, RLENGTH)
        if (!fence) { fence = substr(marker, 1, 1); fence_length = length(marker) }
        else if (substr(marker, 1, 1) == fence && length(marker) >= fence_length) fence = ""
        next
    }
    if (fence) next
    if (line ~ /^#[ \t]+[^ \t]/ && (!title_rule || line ~ title_rule) && (!title_exclude || line !~ title_exclude)) title = 1
    if (line ~ /^## /) {
        heading = trim(substr(line, 4))
        if (!(heading in heading_position)) heading_position[heading] = ++seen_heading
        current = 0
        next
    }
    for (i = 1; i <= header_count; i++) {
        if (header_plain[header[i]] && seen_heading) continue
        key = header_plain[header[i]] ? header[i] ":" : "**" header[i] ":**"
        if (index(line, key) == 1) { header_seen[header[i]]++; header_value[header[i]] = trim(substr(line, length(key) + 1)) }
    }
    for (i = 1; !seen_heading && i <= optional_count; i++) {
        key = optional[i] " "
        if (line == optional[i] || index(line, optional[i] ":") == 1) { optional_seen[optional[i]]++; optional_value[optional[i]] = "" }
        else if (index(line, key) == 1) { optional_seen[optional[i]]++; optional_value[optional[i]] = trim(substr(line, length(key) + 1)) }
    }
    stripped = line
    sub(/^[ \t]*([-*+][ \t]+|[0-9]+[.][ \t]+)?/, "", stripped)
    style = ""
    if (substr(stripped, 1, 2) == "**") { style = "bold"; stripped = substr(stripped, 3) }
    else if (substr(stripped, 1, 1) == "`") { style = "code"; stripped = substr(stripped, 2) }
    found = ""
    for (i = 1; i <= prefix_count; i++) {
        p = prefix[i]
        suffix = style == "bold" ? "(:\\*\\*|\\*\\*:" (p == "UAT" ? "|\\*\\*[ \t]*\\([^)]*\\)[ \t]*:" : "") ")" : style == "code" ? "(:`|`:" (p == "UAT" ? "|`[ \t]*\\([^)]*\\)[ \t]*:" : "") ")" : ":"
        if (stripped ~ ("^" p "-[0-9][0-9][0-9]" suffix)) {
            found = substr(stripped, 1, length(p) + 4)
            if (++ids[found] == 2) error("duplicate ID: " found)
            expected = p == "PR" ? "3. Product requirements" : p == "AC" ? "4. Acceptance criteria - Given/When/Then" : "5. UAT cases"
            if (kind == "ticket" && heading != expected) error(found " defined outside " expected)
            else defined[p]++
            break
        }
    }
    if (found) { current = ++record_count; record_id[current] = found; record_body[current] = line }
    else if (current) record_body[current] = record_body[current] " " trim(line)
}
END {
    if (!known || !folder || !filename_rule) { print "validator error: unknown type or invalid contract" > "/dev/stderr"; exit 2 }
    name = file; sub(/^.*\//, "", name)
    parent = file; if (parent ~ /\//) sub(/\/[^\/]*$/, "", parent); else parent = "."
    if (ENVIRON["SDLC_ALLOW_FOLDER"] != "1" && parent != folder && substr(parent, length(parent) - length(folder), length(folder) + 1) != "/" folder) error("folder must be " folder)
    if (ENVIRON["SDLC_ALLOW_FILENAME"] != "1" && name !~ filename_rule) error("filename must use YYYY-MM-DD-<slug>.md")
    if (!title) error("missing title (# heading)")
    previous = 0
    for (i = 1; i <= heading_count; i++) {
        heading = required_heading[i]
        if (!(heading in heading_position)) error("missing heading: " heading)
        else { if (heading_position[heading] <= previous) error("heading out of order: " heading); previous = heading_position[heading] }
    }
    for (i = 1; i <= header_count; i++) {
        key = header[i]; pattern = header_pattern[key]
        if (header_optional[key] && !header_seen[key]) continue
        if (header_plain[key] && header_seen[key] > 1) error("duplicate header: " key)
        if (!valid_value(header_value[key], header_rule[key]) && (!pattern || header_value[key] !~ pattern)) error("missing or invalid header: " key)
    }
    for (i = 1; i <= optional_count; i++) {
        key = optional[i]
        if (optional_seen[key] && (optional_seen[key] > 1 || optional_value[key] !~ optional_pattern[key])) error("invalid header: " key)
    }
    for (i = 1; i <= front_count; i++) if (!valid_value(front_value[front[i]], front_rule[front[i]])) error("missing or invalid frontmatter: " front[i])
    for (i = 1; i <= prefix_count; i++) if (required_id[prefix[i]] && !defined[prefix[i]]) error("missing defined ID: " prefix[i])
    if (kind == "ticket") for (i = 1; i <= record_count; i++) {
        item = record_id[i]; body = record_body[i]
        if (item ~ /^AC-/) refs(body, "PR", item)
        if (item ~ /^UAT-/) {
            refs(body, "AC", item)
            lower = tolower(body); position = index(lower, "kinds:")
            if (!position) { error(item " missing or invalid observation kinds"); continue }
            kinds = substr(body, position + 6); sub(/\).*/, "", kinds)
            n = split(kinds, values, ","); invalid = !length(trim(kinds))
            for (j = 1; j <= n; j++) if (trim(values[j]) !~ /^(response|state|log|artifact)$/) invalid = 1
            if (invalid) error(item " missing or invalid observation kinds")
        }
    }
    if (failed) exit 1
    print "PASS: " kind " " file
}
