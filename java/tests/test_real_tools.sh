#!/usr/bin/env bash
# Run the hooks with the real google-java-format, Checkstyle and PMD, and prove
# that the bundled configs catch every rule the skills tag as lint-enforced.
# Skipped when a tool is missing, unless REQUIRE_JAVA_TOOLS=1 (as in CI).
set -u
source "$(dirname "$0")/lib.sh"

echo "real tools"
for t in google-java-format checkstyle pmd; do
  if ! "$t" --version >/dev/null 2>&1; then
    [ "${REQUIRE_JAVA_TOOLS:-0}" = 1 ] && { bad "$t runs"; finish; exit 1; }
    echo "  skip: $t is not installed or does not run"
    finish
    exit
  fi
done

new_env
for t in google-java-format checkstyle pmd; do
  replace_tool "$t" "PATH='$PATH' exec '$(command -v "$t")' \"\$@\""
done

# One bad sample per rule. Each goes to <Rule>.java.
samples="$(cat <<'JAVA'
=== AbbreviationAsWordInName
class AbbreviationAsWordInName { void loadXMLDocument() {} }
=== ArrayTypeStyle
class ArrayTypeStyle { void f(String args[]) {} }
=== AvoidStarImport
import java.util.*;
class AvoidStarImport { List<String> f() { return null; } }
=== UnusedImports
import java.util.List;
class UnusedImports {}
=== ClassTypeParameterName
class ClassTypeParameterName<bad> {}
=== ConstantName
class ConstantName { private static final int Bad_Name = 1; }
=== EmptyCatchBlock
class EmptyCatchBlock { void f() { try { f(); } catch (IllegalStateException e) {} } }
=== EqualsHashCode
class EqualsHashCode { @Override public boolean equals(Object o) { return o == this; } }
=== FinalClass
class FinalClass { private FinalClass() {} }
=== GoogleMethodName
class GoogleMethodName { void Bad_name() {} }
=== HideUtilityClassConstructor
class HideUtilityClassConstructor { static int f() { return 1; } }
=== InterfaceIsType
interface InterfaceIsType { int A = 1; }
=== LocalVariableName
class LocalVariableName { int f() { int Bad = 1; return Bad; } }
=== MemberName
class MemberName { private int mBad; }
=== MethodTypeParameterName
class MethodTypeParameterName { <bad> void f(bad b) {} }
=== ModifierOrder
class ModifierOrder { static public void f() {} }
=== MultipleVariableDeclarations
class MultipleVariableDeclarations { private int a, b; }
=== OneTopLevelClass
class OneTopLevelClass {}
class Second {}
=== OverloadMethodsDeclarationOrder
class OverloadMethodsDeclarationOrder { void f() {} void g() {} void f(int i) {} }
=== PackageName
package com.Bad_name;
class PackageName {}
=== ParameterName
class ParameterName { void f(int Bad) {} }
=== TypeName
class TypeName { class bad_type {} }
=== UpperEll
class UpperEll { private long a = 1l; }
=== VisibilityModifier
class VisibilityModifier { public int a; }
=== AvoidPrintStackTrace
class AvoidPrintStackTrace { void f() { try { f(); } catch (IllegalStateException e) { e.printStackTrace(); } } }
=== AvoidThrowingNullPointerException
class AvoidThrowingNullPointerException { void f() { throw new NullPointerException("x"); } }
=== AvoidThrowingRawExceptionTypes
class AvoidThrowingRawExceptionTypes { void f() { throw new RuntimeException("x"); } }
=== DoNotThrowExceptionInFinally
class DoNotThrowExceptionInFinally { void f() { try { f(); } finally { throw new IllegalStateException("x"); } } }
=== DoubleBraceInitialization
class DoubleBraceInitialization { Object f() { return new java.util.ArrayList<String>() {{ add("x"); }}; } }
=== MissingOverride
class MissingOverride implements Runnable { public void run() {} }
=== PreserveStackTrace
class PreserveStackTrace { void f() { try { f(); } catch (IllegalStateException e) { throw new IllegalArgumentException("x"); } } }
=== SystemPrintln
class SystemPrintln { void f() { System.out.println("x"); } }
=== UseTryWithResources
class UseTryWithResources { void f(java.io.InputStream in) throws java.io.IOException { try { in.read(); } finally { in.close(); } } }
JAVA
)"
rules="$(sed -n 's/^=== //p' <<<"$samples")"
tagged="$(grep -rhoE 'lint:(checkstyle|pmd):[A-Za-z]+' "$PLUGIN_SRC/skills" | cut -d: -f3 | sort -u)"
assert_eq "every lint tag in the skills has a sample" "" "$(comm -23 <(echo "$tagged") <(sort <<<"$rules"))"

patch=""
for r in $rules; do
  write_file "$r.java" "$(awk -v r="=== $r" '/^=== /{on = ($0 == r); next} on' <<<"$samples")"$'\n'
  patch="${patch}*** Add File: $r.java"$'\n+x\n'
done

# Idiomatic code that the configs must accept.
write_file Clean.java 'package com.example.deepspace;

import java.io.IOException;
import java.io.InputStream;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class Clean<T, RequestT> {
  private static final Logger logger = LoggerFactory.getLogger(Clean.class);
  private static final int MAX_SIZE = 10;
  private static final long serialVersionUID = 1L;
  @TempDir java.nio.file.Path dir;
  private final List<T> items;

  Clean(List<T> items) {
    this.items = items;
  }

  public static void main(String[] args) {
    SpringApplication.run(Clean.class, args);
  }

  @Test
  void transfer_overLimit_isRejected() throws IOException {
    try (InputStream in = InputStream.nullInputStream()) {
      logger.info("{} {}", in.read(), MAX_SIZE);
    } catch (IllegalStateException expected) {
      // Nothing to clean up.
    }
  }

  record HttpUrl(String host, int port) {}

  @SuppressWarnings("checkstyle:MemberName")
  private int mLegacy;
}
'
patch="${patch}*** Add File: Clean.java"$'\n+x'

run_hook format-on-edit.sh "$(patch_json "$patch")"
run_stop
assert_eq "samples: blocks" 2 "$RC"
assert_not_contains "samples: both linters complete" "$ERR" "failed (exit"
missing=""
for r in $rules; do
  grep -E "/$r\.java:[0-9]+:" <<<"$ERR" | grep -qE "\[$r\]|: $r: " || missing="$missing $r"
done
assert_eq "samples: every rule fires in its own file" "" "$missing"
assert_eq "idiomatic code: no findings" "" "$(grep '/Clean.java:.*[]:] *' <<<"$ERR" | grep -v SuppressWarnings)"

# Only changed lines, with the real output formats and line numbers.
SID=changed-lines
write_file Lines.java $'class Lines {\n  private int a, b;\n\n  void f() {}\n}\n'
commit_all
write_file Lines.java $'class Lines {\n  private int a, b;\n\n  void f() {\n    System.out.println(1);\n  }\n}\n'
run_hook format-on-edit.sh "$(edit_json Lines.java)"
run_stop
assert_contains "changed line: reported" "$ERR" "Lines.java:5: SystemPrintln:"
assert_not_contains "unchanged line: not reported" "$ERR" "MultipleVariableDeclarations"

# Checkstyle must be understood in any locale.
SID=locale
JAVA_TOOL_OPTIONS="-Duser.language=de" run_hook format-on-edit.sh "$(edit_json Clean.java)"
write_file Clean.java "$(cat "$WORK/Clean.java")"$'\n// changed\n'
JAVA_TOOL_OPTIONS="-Duser.language=de" run_stop
assert_eq "German locale: clean stop, no failure notice" "0:" "$RC:$OUT$ERR"

SID=format
write_file .google-java-format ''
write_file Fmt.java $'import java.util.List;\nclass Fmt { int a;\n      int b; }\n'
run_hook format-on-edit.sh "$(edit_json Fmt.java)"
assert_eq "google-java-format: formats and keeps the unused import" $'import java.util.List;\n\nclass Fmt {\n  int a;\n  int b;\n}' "$(cat "$WORK/Fmt.java")"

finish
