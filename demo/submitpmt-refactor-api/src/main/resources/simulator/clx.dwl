%dw 2.0
output application/xml writeDeclaration=false
ns soapenv http://schemas.xmlsoap.org/soap/envelope/
ns ns0 http://clearxchange.com/release4_0
// CLX / EWS, the Zelle network. The scenario name decides the recipient type.
var s = vars.scenario
var op = (vars.operation splitBy " ")[1]
var standard = s contains "STANDARD"
var unknown = s contains "UNKNOWN"
var restricted = s == "RESTRICTED"
var active = !unknown and !restricted
var ok = { ns0#status: "success" }
fun failed(code, text) = {
	ns0#status: "failure",
	ns0#"failure-reason-code": code,
	ns0#"failure-reason-description": text
}
---
soapenv#Envelope: {
	soapenv#Body:
		if (op startsWith "ValidateRecipientRequest") {
			ns0#"ValidateRecipientResponse4.6":
				if (s == "BAD_RECIPIENT") { ns0#"response-context": failed("invalid-token", "Simulator: recipient is not valid") }
				else {
					ns0#"response-context": ok,
					ns0#"match-recipient-response": {
						ns0#token: {
							ns0#"normalized-value": payload.Envelope.Body[0].target."target-entity-located-by"."target-identifier".identifier,
							ns0#status: if (active) "active" else if (restricted) "restricted" else "not-found"
						},
						(ns0#"active-payment-profile": {
							ns0#"profile-base-info": {
								ns0#id: "DEMO-PROFILE-01",
								ns0#"acceptance-mode": "auto",
								ns0#"can-receive-real-time-payments": if (standard) "false" else "true"
							},
							ns0#"personal-profile": {
								ns0#"first-name": "Riley",
								ns0#"last-name": "Receiver"
							},
							ns0#customer: { ns0#"belongs-to": "DMO" }
						}) if (active)
					},
					ns0#"zelle-risk-score": {
						ns0#status: "success",
						ns0#model: {
							ns0#attribute: { ns0#key: "zfc_flag", ns0#value: "0" },
							ns0#attribute: { ns0#key: "days_since_profile_update", ns0#value: "120" },
							ns0#attribute: { ns0#key: "token_tenure", ns0#value: "365" }
						}
					}
				}
		}
		else if (op startsWith "AddPaymentRequest") {
			ns0#"AddPaymentResponse4.5": {
				ns0#"response-context":
					if (s contains "CLX_REJECT") failed("payment-rejected", "Simulator: payment rejected by CLX")
					else if (s == "POST_DATE" or s == "RELEASE_FAILS") failed("payment-rejected", "Simulator: payment rejected by CLX")
					else ok
			}
		}
		else if (op startsWith "ChangePaymentStatusRequest") {
			ns0#"ChangePaymentStatusResponse4.6": {
				ns0#"response-context": if (s contains "CHANGE_REJECT") failed("status-rejected", "Simulator: status change rejected") else ok
			}
		}
		else {}
}
