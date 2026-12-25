# shop

Small order service. `src/events.ts` publishes `order.created`, which the Go
billing service and the Java ledger consume. Tests run with `npm test`.
