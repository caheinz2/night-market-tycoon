# Sums up the logs of processes that ran game/tests/run.gd side by side. Shows
# what each failed test printed, and leaves out the rest. Exits with 1 unless
# every test ran and passed, and every process got to its end.
function is_error(line) { return line ~ /SCRIPT ERROR|Parse Error|^ERROR:/ }
function close_log() {
	if (log_name == "") return
	if (test != "") { bad[test] = 1; why[test] = why[test] "  the run stopped during this test\n" }
	else if (!finished) { broken = broken "a test process stopped before its end, after: " (last == "" ? "starting" : last) "\n" }
	test = ""; last = ""; finished = 0
}
FNR == 1 { close_log(); log_name = FILENAME }
/^@start / { test = $2 " " $3; order[++started] = test; next }
/^@fail / {
	sub(/^@fail /, "")
	if (test == "") loose = loose $0 "\n"
	else { bad[test] = 1; sub(/^[^:]*: /, ""); why[test] = why[test] "  " $0 "\n" }
	next
}
/^@end / { took[$3 " " $4] = $2; ended++; last = test; test = ""; next }
/^@finished / { finished = 1; complete++; if ($2 > found) found = $2; next }
test != "" {
	if (is_error($0)) bad[test] = 1
	printed[test] = printed[test] "    " $0 "\n"
	next
}
# Outside any test, such as a script that doesn't load. Every process says so, once is enough.
{
	if (is_error($0)) {
		loose_errors = 1
		if (!($0 in seen)) outside = outside "(outside any test, " (last == "" ? "before the first" : "after " last) ")\n"
	}
	if (!($0 in seen)) { seen[$0] = 1; outside = outside $0 "\n" }
}
END {
	close_log()
	if (complete < ARGC - 1 && broken == "") broken = (ARGC - 1 - complete) " of " (ARGC - 1) " test processes never got to their end\n"
	for (i = 1; i <= started; i++) for (j = i; j > 1 && took[order[j]] + 0 > took[order[j - 1]] + 0; j--) {
		swap = order[j]; order[j] = order[j - 1]; order[j - 1] = swap
	}
	print "slowest:"
	for (i = 1; i <= started && i <= 5; i++) printf "  %5.1f s  %s\n", took[order[i]] / 1000, order[i]
	if (loose_errors || loose != "" || broken != "") printf "\n%s", outside
	for (i = 1; i <= started; i++) if (order[i] in bad) {
		failed++
		printf "\nFAIL %s\n%s%s", order[i], why[order[i]], printed[order[i]]
	}
	if (loose != "" || broken != "") printf "\n%s%s", loose == "" ? "" : "FAIL " loose, broken
	printf "\n%d of %d tests ran, %d failed\n", ended, found, failed
	exit (failed || loose_errors || loose != "" || broken != "" || !found || ended != found)
}
