%dw 2.0
output application/json
// FTCXC data service. The payment calls send back what they were given, plus an Id.
var s = vars.route.scenario
var op = vars.route.operation
---
if (vars.route.httpStatus != 200) { Message: "Stub: FTCXC data service error" }
else if (op == "CheckCountAndDuplicate") {
	AllowTransaction: s != "LIMIT",
	IsDuplicate: s == "DUPLICATE"
}
else if (op == "ResetCount") { AllowTransaction: true, IsDuplicate: false }
else if (op == "Customer/GetByALKMemberId") {
	CXCCustomerID: "DEMO-CUSTOMER-0001",
	OSICoreId: 1000001,
	ALKMemberId: payload.ALKMemberId
}
else if (op == "Memo/Validate") { MemoIsValid: s != "BAD_MEMO" }
else if (op == "Payment/Insert") payload ++ {
	Id: 1001,
	CreatedDate: now() as String {format: "yyyy-MM-dd"}
}
else if (op == "Payment/UpdatePaymentStatus") {
	Id: 1002,
	CXCPaymentID: payload.CXCPaymentID,
	Amount: 25.00,
	InitiationTime: (now() as String {format: "yyyy-MM-dd'T'HH:mm:ss"}) ++ "Z",
	CreatedDate: now() as String {format: "yyyy-MM-dd"},
	ProductType: "p2p",
	Memo: "Demo lunch",
	Status: payload.Status,
	RecipientToken: payload.RecipientToken,
	RecipientFirstName: "Riley",
	RecipientLastName: "Receiver",
	RecipientPaymentProfileId: payload.RecipientPaymentProfileId,
	RecipientOrganizationId: payload.RecipientOrgId,
	Expedited: payload.Expedited,
	SenderAccountNo: "1000000099",
	SenderId: "demo-actor",
	SenderOrgId: "FTF",
	SenderName: "Morgan Member",
	TransactionType: "DEBIT"
}
else { Success: true }
