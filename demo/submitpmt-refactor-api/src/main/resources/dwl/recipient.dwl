%dw 2.0
output application/json
// Reads the CLX reply once. Every later step uses these plain names instead of XML paths.
var reply = vars.clxValidateRes.Envelope.Body."ValidateRecipientResponse4.6"
var match = reply."match-recipient-response"
var profile = match."active-payment-profile"
var base = profile."profile-base-info"
var isActive = match.token.status == "active"
---
{
	status: reply."response-context".status default "",
	failureCode: reply."response-context"."failure-reason-code" default "",
	tokenStatus: match.token.status,
	normalizedToken: match.token."normalized-value",
	directoryReference: match."directory-reference-number",
	acceptanceMode: if (isActive) (base."acceptance-mode" default (match.acceptancemodeBusinessProfile default "")) else "",
	canReceiveRealTime: if (isActive) (base."can-receive-real-time-payments" default (match.canreceiveexpeditedpaymentsBusinessProfile default "")) else "",
	expedited: base."can-receive-real-time-payments",
	hasProfile: profile."personal-profile" != null or profile."business-profile" != null,
	profileId: base.id,
	businessProfileId: profile."business-profile".id,
	firstName: profile."personal-profile"."first-name",
	lastName: profile."personal-profile"."last-name",
	businessName: profile."business-profile"."business-name",
	orgId: profile.customer."belongs-to",
	riskScoreStatus: reply."zelle-risk-score".status,
	riskScores: ((reply."zelle-risk-score".model.*attribute default []) map ((item) -> { key: item.key, value: item.value }))
}
