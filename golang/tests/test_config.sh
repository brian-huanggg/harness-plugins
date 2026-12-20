#!/usr/bin/env bash
set -u
source "$(dirname "$0")/lib.sh"
resolve_real_tools

echo "config selection"

PKG=$'// Package main is a test.\npackage main\n\nfunc main() {}\n'

# Repo's own config wins: bundled depguard (io/ioutil ban) does not apply.
IOUTIL=$'// Package main is a test.\npackage main\n\nimport "io/ioutil"\n\nfunc main() { _ = ioutil.Discard }\n'
new_env
write_file go.mod "$GO_MOD"
write_file main.go "$PKG"
commit_all
agent_edit main.go "$IOUTIL"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "no repo config: bundled depguard applies" 2 "$RC"
assert_contains "no repo config: depguard named" "$ERR" "(depguard)"

new_env
write_file go.mod "$GO_MOD"
write_file .golangci.yml $'version: "2"\nlinters:\n  default: none\n  enable:\n    - errcheck\n'
write_file main.go "$PKG"
commit_all
agent_edit main.go "$IOUTIL"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "repo config: bundled depguard not applied" 0 "$RC"
assert_eq "repo config: silent" "" "$ERR"
agent_edit main.go $'// Package main is a test.\npackage main\n\nimport "os"\n\nfunc main() { os.Remove("x") }\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "repo config: its own linter fires" 2 "$RC"
assert_contains "repo config: errcheck named" "$ERR" "(errcheck)"
assert_not_contains "repo config: no bundled linter noise" "$ERR" "(gosec)"

# Repo config in a parent directory of the module is found (walk-up, up to the repo root).
new_env
write_file .golangci.yml $'version: "2"\nlinters:\n  default: none\n  enable:\n    - errcheck\n'
write_file svc/go.mod "$GO_MOD"
write_file svc/main.go "$PKG"
commit_all
agent_edit svc/main.go "$IOUTIL"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "parent config: bundled depguard not applied" 0 "$RC"
agent_edit svc/main.go $'// Package main is a test.\npackage main\n\nimport "os"\n\nfunc main() { os.Remove("x") }\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "parent config: its own linter fires" 2 "$RC"
assert_contains "parent config: errcheck named" "$ERR" "(errcheck)"
assert_not_contains "parent config: no bundled linter noise" "$ERR" "(gosec)"

# Test files: gochecknoglobals and forbidigo are off.
new_env
write_file go.mod "$GO_MOD"
write_file main.go "$PKG"
write_file main_test.go $'package main\n\nimport "testing"\n\nfunc TestX(t *testing.T) {\n\tt.Parallel()\n}\n'
commit_all
TESTCODE=$'package main\n\nimport "testing"\n\nvar table = []int{1, 2}\n\nfunc TestX(t *testing.T) {\n\tt.Parallel()\n\tif len(table) == 0 {\n\t\tpanic("empty")\n\t}\n}\n'
agent_edit main_test.go "$TESTCODE"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "test file: globals and panic allowed" 0 "$RC"
assert_eq "test file: silent" "" "$ERR"

new_env
write_file go.mod "$GO_MOD"
write_file main.go "$PKG"
write_file util.go $'package main\n'
commit_all
agent_edit util.go $'package main\n\nvar table = []int{1, 2}\n\nfunc check() {\n\tif len(table) == 0 {\n\t\tpanic("empty")\n\t}\n}\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "non-test file: still flagged" 2 "$RC"
assert_contains "non-test file: gochecknoglobals" "$ERR" "(gochecknoglobals)"
assert_contains "non-test file: forbidigo" "$ERR" "(forbidigo)"

# Go version gating: go 1.21 module => intrange/copyloopvar silent; 1.22 => they fire.
LOOPS=$'// Package main is a test.\npackage main\n\nfunc main() {\n\tfor i := 0; i < 3; i++ {\n\t\tprintln(i)\n\t}\n\tfor _, v := range []int{1} {\n\t\tv := v\n\t\tprintln(v)\n\t}\n}\n'
for ver in 1.21 1.22; do
  new_env
  write_file go.mod $'module example.com/m\n\ngo '"$ver"$'\n'
  write_file main.go "$PKG"
  commit_all
  agent_edit main.go "$LOOPS"
  run_hook lint-on-stop.sh "$(stop_json)"
  if [ "$ver" = 1.21 ]; then
    assert_eq "go $ver: loop linters silent" 0 "$RC"
  else
    assert_eq "go $ver: loop linters fire" 2 "$RC"
    assert_contains "go $ver: intrange" "$ERR" "(intrange)"
    assert_contains "go $ver: copyloopvar" "$ERR" "(copyloopvar)"
  fi
done

finish
