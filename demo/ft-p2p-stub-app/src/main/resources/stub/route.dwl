%dw 2.0
output application/java
// Works out which system and operation the main app is calling, and how to answer.
// The scenario comes from the correlation ID: DEMO-<SCENARIO>-<anything>
var path = attributes.requestPath default ""
var parts = (correlationId default "") splitBy "-"
var scenario = if (parts[0] == "DEMO") (parts[1] default "REALTIME") else "REALTIME"
var system =
	if (path startsWith "/FTCXCDataService/") "FTCXC"
	else if (path startsWith "/P2P-ws/") "CLX"
	else if (path startsWith "/v2/EFMS/") "EFMS"
	else if (path startsWith "/DNA") "DNA"
	else if (path == "/demo/dna-post-date") "DNA-DB"
	else if (path == "/email") "EMAIL"
	else if (path startsWith "/2010-04-01/") "TWILIO"
	else "UNKNOWN"
var lastPart = (path splitBy "/")[-1]
var operation =
	if (system == "CLX") (keysOf(payload.Envelope.Body)[0] as String)
	else if (lastPart == "DNAAccountHoldMaintenance")
		(if (payload.requests.requestBase.inactiveDate != null) "ReleaseHold" else "PlaceHold")
	else if (lastPart == "TransactionMgmt")
		(if (payload.ResetTransactionCount == "true") "ResetCount" else "CheckCountAndDuplicate")
	else if (system == "FTCXC") ((path splitBy "/")[-2] ++ "/" ++ lastPart)
	else lastPart
var httpStatus =
	if (system == "UNKNOWN") 404
	else if (scenario == "FTCXC_DOWN" and operation == "Customer/GetByALKMemberId") 500
	else if (scenario == "DNA_400" and operation == "PlaceHold") 400
	else if (scenario == "EFMS_DOWN" and system == "EFMS") 503
	else if ((scenario contains "EMAIL_DOWN") and system == "EMAIL") 500
	else 200
---
{
	scenario: scenario,
	system: system,
	operation: operation,
	httpStatus: httpStatus,
	delayMs: if (scenario == "CLX_TIMEOUT" and (operation startsWith "AddPaymentRequest")) (p('stub.timeoutDelayMs') as Number) else 0
}
