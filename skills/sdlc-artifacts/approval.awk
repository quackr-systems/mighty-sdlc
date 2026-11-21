BEGIN {
    path = ENVIRON["SDLC_PATH"]; kind = ENVIRON["SDLC_KIND"]; run = ENVIRON["SDLC_RUN"]; actor = ENVIRON["SDLC_ACTOR"]; object = ENVIRON["SDLC_OBJECT"]
}
tolower(substr($0, 1, 14)) == "sdlc-approval:" {
    line = $0
    sub(/^[^:]*:[ \t]*/, "", line)
    records[++count] = line
}
END {
    for (i = count; i >= 1; i--) {
        n = split(records[i], field, "[|]")
        if (n != 6) {
            if (n >= 6 && field[6] == path) { print "FAIL: malformed SDLC-Approval receipt for " path; exit }
            print "WARN: unattributed malformed SDLC-Approval receipt ignored" > "/dev/stderr"
            continue
        }
        if (field[6] != path) continue
        if (field[1] !~ /^(human|machine)$/ || field[2] !~ /^[A-Za-z0-9][A-Za-z0-9._-]*$/ || field[3] !~ /^[0-9a-f]+$/ || (length(field[3]) != 40 && length(field[3]) != 64) || field[4] !~ /[^ \t]/ || field[5] !~ /^(approved|rejected|superseded)$/) {
            print "FAIL: invalid SDLC-Approval trailer for " path; exit
        }
        if (field[1] != kind || (run != "" && field[2] != run) || (actor != "" && field[4] != actor)) continue
        if (field[3] != object) { print "FAIL: latest " kind " decision for " path " is stale"; exit }
        print "PASS: " kind " receipt for " path " in run " field[2] "; decision " field[5]; exit
    }
}
