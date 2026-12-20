# Writing Gherkin

Gherkin is the shared language between spec, tests, and every service. Write it so that a service in any language can run it unchanged.

## Shape

```gherkin
@api @go @java
Feature: Apply a coupon at checkout
  A shopper can reduce an order total with a valid coupon.

  Background:
    Given a cart containing 2 items priced 50.00 each

  Scenario: A valid coupon reduces the total
    Given an active coupon "SAVE10" worth 10 percent
    When the shopper applies coupon "SAVE10"
    Then the order total is 90.00

  Scenario: An expired coupon is rejected
    Given an expired coupon "OLD5"
    When the shopper applies coupon "OLD5"
    Then the request is rejected with reason "coupon_expired"
    And the order total is 100.00
```

- One `Feature` per file. One behavior per `Scenario`.
- The file name is kebab-case and matches the feature: `apply-coupon.feature`.
- Use `Scenario Outline` with `Examples` for the same behavior over many inputs. Do not use it to bundle different behaviors.
- `Background` holds only context every scenario needs. Keep it short.

## Wording

- **Write at the boundary.** Say "the shopper applies coupon", not "CouponService.apply is called". A step names what an outside caller does or sees.
- **Domain words only.** Use the project glossary (`GLOSSARY.md`) so the same word means the same thing in every service.
- **Given sets state, When acts, Then observes.** One `When` per scenario. `Then` asserts what is visible at the boundary, not private state or the database.
- **Build `Given` state through the public boundary** (an API call, an event, a seed endpoint), never by writing to another service's storage. This is what lets each language run the scenario with its own fixtures.
- **Exact literals in examples.** Show real values (`90.00`, `"coupon_expired"`), taken from the spec, not computed the way the code computes them.
- **No UI mechanics.** Not "click the Apply button". Say what the user does in domain terms.

## Tags

| Tag | Meaning |
| --- | --- |
| `@go` `@java` `@ts` | Services in that language must pass this scenario. Add a tag per owner. |
| `@api` `@event` `@cli` `@ui` | The boundary the scenario drives. |
| `@wip` | Not ready; runners exclude it. Never merge a `@wip` scenario as done. |

Tag at feature level when every scenario shares it, and at scenario level when it does not. A scenario with no language tag is a mistake: nobody runs it.

## Checklist before running

- Could a service written in another language run this unchanged?
- Does every `Then` observe something a caller can observe?
- Is each example value a literal from the spec?
- Does the file name say the behavior, not the implementation?
