%dw 2.0
output application/java
import submitpmt::Mask
// The same fields every time. Callers set vars.log = { step, outcome, ... }
---
write(Mask::mask({
	correlationId: correlationId,
	requestId: vars.requestId,
	step: vars.log.step,
	outcome: Mask::text(vars.log.outcome),
	cxcPaymentId: if (vars.isExisting default false) vars.requestPayload.CXCPaymentID else vars.paymentId,
	tokenType: vars.tokenType,
	errorCategory: vars.log.errorCategory,
	errorType: vars.log.errorType,
	message: if (vars.log.message != null) Mask::text(vars.log.message) else null,
	elapsedMs: (now() - vars.startedAt) as Number {unit: "milliseconds"}
} filterObject ((value) -> value != null)), "application/json", {indent: false})
