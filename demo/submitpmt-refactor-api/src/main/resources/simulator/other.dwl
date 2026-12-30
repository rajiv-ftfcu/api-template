%dw 2.0
output application/json
// EFMS fraud check, email and text messages. Nothing is really sent.
---
if (vars.operation startsWith "EFMS") {
	transactionKey: payload.baseTransaction.transactionKey,
	additionalData: { Response: if (vars.scenario == "FRAUD_DECLINE") "decline" else "allow" }
}
else { status: "accepted, nothing was sent" }
