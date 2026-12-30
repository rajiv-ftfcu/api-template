%dw 2.0
output application/json
// Turns either CLX payment reply into { status, code, description }
var body = vars.clxPaymentRes.Envelope.Body
var fault = body.Fault.detail.ValidationError
var added = body."AddPaymentResponse4.5"."response-context"
var changed = body."ChangePaymentStatusResponse4.6"."response-context"
---
if (vars.isExisting) {
	status: changed.status,
	code: changed."failure-reason-code",
	description: changed."failure-reason-description"
}
else {
	status: added.status,
	code: added."failure-reason-code",
	// Kept as today: the description holds the reason code
	description:
		if (added."failure-reason-description" != null) added."failure-reason-code"
		else if (vars.tokenType == "Unknown" and ((fault default "") contains "'ns0:line1' is not valid")) "address-required"
		else fault
}
