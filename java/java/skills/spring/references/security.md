Upstream: Spring Boot, Spring Framework and Spring Security reference documentation (current pages, retrieved 2026-12-20)

# Security

- [judgment] Configure HTTP security with a `SecurityFilterChain` `@Bean` built from the `HttpSecurity` lambda DSL. ([Spring](https://docs.spring.io/spring-security/reference/servlet/configuration/java.html))
  - It is the supported way since Spring Security 5.7 and the only way on Boot 3.
- [judgment] Never extend `WebSecurityConfigurerAdapter`. It was removed in Spring Security 6 (Boot 3). ([Spring blog](https://spring.io/blog/2022/02/21/spring-security-without-the-websecurityconfigureradapter))
  - Code that uses it does not compile on Boot 3.
- [judgment] Use `authorizeHttpRequests` and `requestMatchers`. Do not use `authorizeRequests` (deprecated) or the removed `antMatchers` and `mvcMatchers`. ([Spring](https://docs.spring.io/spring-security/reference/servlet/configuration/java.html))
  - `antMatchers` and `mvcMatchers` were removed in Spring Security 6, and `authorizeRequests` is deprecated.
- [judgment] Deny by default: list the public paths, then end the chain with `anyRequest().authenticated()`. ([Spring](https://docs.spring.io/spring-security/reference/servlet/configuration/java.html))
  - A new endpoint is then protected until someone opens it on purpose.
- [judgment] Use method security with `@EnableMethodSecurity` (min Spring Security 5.6), and do not use `@EnableGlobalMethodSecurity`. ([Spring](https://docs.spring.io/spring-security/reference/servlet/authorization/method-security.html))
  - The old annotation is deprecated and lacks the current defaults.
- [judgment] Store passwords with the delegating `PasswordEncoder` (`PasswordEncoderFactories.createDelegatingPasswordEncoder()`) or BCrypt. Never store plain text or use a no-op encoder. ([Spring](https://docs.spring.io/spring-security/reference/features/authentication/password-storage.html))
  - The delegating encoder lets you raise the algorithm later without breaking old hashes.
- [judgment] Keep CSRF protection on for browser sessions. Disable it only for a stateless, token-authenticated API, and say so in a comment. ([Spring](https://docs.spring.io/spring-security/reference/servlet/exploits/csrf.html))
  - Disabling it on a session-based app opens it to cross-site request forgery.
- [judgment] For token APIs, use the resource server support, `oauth2ResourceServer(o -> o.jwt(...))`, not a hand-written token filter. ([Spring](https://docs.spring.io/spring-boot/reference/web/spring-security.html#web.security.oauth2))
  - The built-in support validates signatures, expiry and issuer.
- [judgment] Configure CORS through a `CorsConfigurationSource` bean with an explicit origin list. ([Spring](https://docs.spring.io/spring-security/reference/servlet/configuration/java.html))
  - One reviewed list beats annotations scattered over controllers.
- [judgment] Do not register a custom filter as a `@Component` `Filter` as well as in the chain. Add it with `addFilterBefore` or `addFilterAfter`. ([Spring](https://docs.spring.io/spring-security/reference/servlet/configuration/java.html))
  - A servlet-registered filter bean runs twice.
- [judgment] Do not log credentials, tokens or personal data. Do not expose them in exception messages. ([Spring](https://docs.spring.io/spring-boot/reference/features/logging.html))
  - Logs outlive the request and reach many readers.
- [judgment] Secure Actuator endpoints in the same chain. See [observability](observability.md). ([Spring](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.security))
  - Exposed endpoints leak configuration and let attackers change log levels.
