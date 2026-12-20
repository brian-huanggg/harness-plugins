Upstream: Google Java Style Guide (no published revision; text retrieved 2026-12-20); Effective Java, 3rd ed. (cited by item number)

# Naming

- [lint:checkstyle:PackageName] Package names are all lowercase with no underscores, and consecutive words are concatenated (`com.example.deepspace`). ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.1-package-names))
- [lint:checkstyle:TypeName] Class, interface, record, enum and annotation names are UpperCamelCase. ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.2-class-names))
- [lint:checkstyle:GoogleMethodName] Method names are lowerCamelCase. Underscores are allowed only to separate logical parts of a test method name. ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.3-method-names))
- [lint:checkstyle:ConstantName] Constants are `UPPER_SNAKE_CASE`, and only for `static final` fields that are deeply immutable. A mutable `static final` is not a constant. ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.4-constant-names))
- [lint:checkstyle:MemberName] Non-constant fields are lowerCamelCase, with no `m` or `_` prefix. ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.5-non-constant-field-names))
- [lint:checkstyle:ParameterName] Parameter names are lowerCamelCase, and one-character names are avoided in public methods. ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.6-parameter-names))
- [lint:checkstyle:LocalVariableName] Local variable names are lowerCamelCase, even for `final` locals. ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.7-local-variable-names))
- [lint:checkstyle:ClassTypeParameterName] Type variables are one capital letter optionally followed by a digit (`T`, `E2`), or a class-style name followed by `T` (`RequestT`). The same rule covers method type parameters (`MethodTypeParameterName`). ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.8-type-variable-names))
- [lint:checkstyle:AbbreviationAsWordInName] Treat acronyms as words: `HttpUrl`, `loadXmlDocument`, not `HTTPURL` or `loadXMLDocument`. ([Google](https://google.github.io/styleguide/javaguide.html#s5.3-camel-case))
- [judgment] Name classes by what they are, not by a pattern suffix. Avoid `Impl`, `Manager`, `Helper`, `Util` and `Abstract` prefixes unless the type truly is one.
  - A suffix names the pattern, not the role, and usually signals a missing concept.
- [judgment] Name methods as verbs or verb phrases, and boolean accessors as predicates (`isEmpty`, `hasNext`). ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.3-method-names))
  - Callers read `if (order.isPaid())` as a sentence.
- [judgment] Name a test class after the class under test with a `Test` suffix (`OrderServiceTest`); use `IT` for integration tests only if the repo's build separates them. ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.2-class-names))
  - The build tool picks tests by name, so a consistent suffix keeps them discoverable.
- [judgment] Do not use `_` as an identifier. The unnamed variable `_` for unused bindings needs Java 22 (min Java 22), above the floor. ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.9-unnamed-variables))
  - Before Java 22 a lone underscore is a compile error, and later it has a specific meaning.

```java
package com.example.billing;

record InvoiceLine(String sku, int quantity) {}

final class InvoiceCalculator {
  static final int MAX_LINES = 500;

  private final HttpUrlBuilder urlBuilder = new HttpUrlBuilder();

  boolean isOverLimit(java.util.List<InvoiceLine> lines) {
    return lines.size() > MAX_LINES;
  }

  String endpoint() {
    return urlBuilder.build();
  }
}

final class HttpUrlBuilder {
  String build() {
    return "https://example.com";
  }
}
```
