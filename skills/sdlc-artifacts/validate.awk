function error(message) { print "FAIL: " message; failed = 1 }
function trim(value) { sub(/^[ \t]+/, "", value); sub(/[ \t]+$/, "", value); return value }
function valid_value(value, rule) {
    if (rule == "text") return value ~ /[^ \t]/
    if (rule == "date") return value ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/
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
    else if ($2 == "heading") required_heading[++heading_count] = $3
    else if ($2 == "header") { header[++header_count] = $3; header_rule[$3] = $4 }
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
    if (line ~ /^#[ \t]+[^ \t]/) title = 1
    if (line ~ /^## /) {
        heading = trim(substr(line, 4))
        if (!(heading in heading_position)) heading_position[heading] = ++seen_heading
        current = 0
        next
    }
    for (i = 1; i <= header_count; i++) {
        key = "**" header[i] ":**"
        if (index(line, key) == 1) header_value[header[i]] = trim(substr(line, length(key) + 1))
    }
    stripped = line
    sub(/^[ \t]*([-*+][ \t]+|[0-9]+[.][ \t]+)?(\*\*)?/, "", stripped)
    found = ""
    for (i = 1; i <= prefix_count; i++) {
        p = prefix[i]
        if (stripped ~ ("^" p "-[0-9][0-9][0-9](:|\\*\\*)")) {
            found = substr(stripped, 1, length(p) + 4)
            if (++ids[found] == 2) error("duplicate ID: " found)
            defined[p]++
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
    for (i = 1; i <= header_count; i++) if (!valid_value(header_value[header[i]], header_rule[header[i]])) error("missing or invalid header: " header[i])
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
