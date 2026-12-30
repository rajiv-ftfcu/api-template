%dw 2.0
output application/java
// The scenario is the middle part of the correlation ID: DEMO-<SCENARIO>-<number>
var parts = (correlationId default "") splitBy "-"
---
if (parts[0] == "DEMO") (parts[1] default "REALTIME") else "REALTIME"
