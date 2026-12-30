%dw 2.0
output application/json
// EFMS fraud check, email and text messages.
var r = vars.route
---
if (r.httpStatus != 200) { message: "Stub: " ++ r.system ++ " is not available" }
else if (r.system == "EFMS") {
	transactionKey: payload.baseTransaction.transactionKey,
	additionalData: { Response: if (r.scenario == "FRAUD_DECLINE") "decline" else "allow" }
}
else { status: "accepted, nothing was sent" }
