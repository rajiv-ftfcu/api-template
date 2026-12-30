%dw 2.0
output application/json
// Takes the money from the member (1) and adds it to the settlement account (2)
var payment = vars.payment
var amount = payment.Amount as Number
var memo = (if (vars.isExisting) payment.Memo else vars.requestPayload.Memo) default ""
fun entry(number, parent, account, balance, code) = {
	parentRequestNumber: parent,
	requestNumber: number,
	accountNumber: account as Number,
	availMethodCode: "ONLI",
	description: "P2P Transfer - " ++ memo,
	feeCostDeferredYN: true,
	fundBalanceTypes: { fundBalanceType: [{
		fundBalanceAmount: balance,
		fundTypeCode: "EL",
		fundTypeDetailCode: "IMED"
	}] },
	funds: { fund: [{
		clearingCategoryCode: "IMED",
		fundAmount: balance,
		fundTypeCode: "EL",
		fundTypeDetailCode: "INTR",
		numberOfItems: 1
	}] },
	isCashBoxTransaction: false,
	overrideCashBoxNumber: 1,
	rtxnEntityAttributes: { rtxnEntityAttribute: [{
		entityAttribute: payment.CXCPaymentID,
		entityAttributeCode: "CXCPMTID"
	}] },
	transactionAmount: amount,
	transactionTypeCode: code
}
---
{
	requests: {
		requestBase: [
			entry("1", "", payment.SenderAccountNo default "", ("-" ++ amount) as Number, "WTHD"),
			entry("2", "1", p('dna.P2PSettlementACH'), amount, "GLR")
		]
	}
}
