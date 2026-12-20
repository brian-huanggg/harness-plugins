Upstream: Spring Boot, Spring Framework and Spring Security reference documentation (current pages, retrieved 2026-12-20)

# Data and transactions

- [judgment] Put `@Transactional` on service methods that form a unit of work, not on controllers or repositories. Keep remote calls out of the transaction. ([Spring](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/annotations.html))
  - A transaction should be short, and a slow call inside it holds a database connection.
- [judgment] Remember that `@Transactional` works through a proxy. A call from another method of the same class (self-invocation) or on a non-visible method does not start a transaction. Split the code into another bean when you need one. ([Spring](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/annotations.html#transaction-declarative-annotations-method-visibility))
  - The annotation is silently ignored, so the bug shows up only as missing atomicity.
- [judgment] Mark read-only service methods `@Transactional(readOnly = true)`. ([Spring](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/annotations.html#transaction-declarative-attransactional-settings))
  - It lets the persistence provider skip dirty checking.
- [judgment] Remember that rollback happens by default only for unchecked exceptions. Add `rollbackFor` when a checked exception must roll back. ([Spring](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/annotations.html#transaction-declarative-attransactional-settings))
  - A checked exception otherwise commits partial work.
- [judgment] Set `spring.jpa.open-in-view=false`. Load what the view needs inside the service and return DTOs. ([Spring](https://docs.spring.io/spring-boot/reference/data/sql.html#data.sql.jpa-and-spring-data.open-entity-manager-in-view))
  - Open-in-view holds a database connection for the whole request and hides lazy-loading queries.
- [judgment] Declare associations `fetch = FetchType.LAZY`. Avoid N+1 queries: use a fetch join, `@EntityGraph`, or a projection for the data a use case needs. ([Spring Data](https://docs.spring.io/spring-data/jpa/reference/jpa/query-methods.html#jpa.entity-graph))
  - Lazy associations loaded in a loop issue one query per row.
- [judgment] Do not make JPA entities records. Entities need a no-argument constructor and are not final. Return records as DTOs or projections. ([Spring Data](https://docs.spring.io/spring-data/jpa/reference/jpa/query-methods.html))
  - JPA proxies and mutates entities, which records forbid.
- [judgment] Bind query values as parameters (`:name` or method parameters). Never build SQL or JPQL by string concatenation. ([Spring Data](https://docs.spring.io/spring-data/jpa/reference/jpa/query-methods.html))
  - Concatenation allows SQL injection.
- [judgment] Use `JdbcClient` (min Boot 3.2 and Spring Framework 6.1) for plain SQL, and derived or `@Query` methods on a repository interface for JPA. ([Spring](https://docs.spring.io/spring-boot/reference/data/sql.html#data.sql.jdbc-client))
  - Do not hand-write a repository class when Spring Data generates it.
- [judgment] Manage the schema with Flyway or Liquibase, and set `spring.jpa.hibernate.ddl-auto` to `none` or `validate` outside tests. ([Spring](https://docs.spring.io/spring-boot/reference/data/sql.html))
  - `update` and `create` can change or drop production tables.
- [judgment] Use `Propagation.REQUIRES_NEW` rarely and say why in a comment. ([Spring](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/tx-propagation.html))
  - It opens a second connection and can deadlock against the outer transaction.
- [judgment] Keep the default HikariCP pool. Change its size only from measurement. ([Spring](https://docs.spring.io/spring-boot/reference/data/sql.html#data.sql.datasource.connection-pool))
  - A larger pool often makes the database slower.
