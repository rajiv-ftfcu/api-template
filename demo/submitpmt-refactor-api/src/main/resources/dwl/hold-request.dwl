%dw 2.0
output application/json
// Places or releases a DNA hold. vars.release has the dates and sequence number for a release.
var isRelease = vars.operation == "DNA ReleaseHold"
---
{
	requests: {
		requestBase: {
			accountNumber: vars.release.accountNumber default vars.payment.SenderAccountNo,
			holdTypeCode: vars.release.holdType default p('submitpmt.holdType'),
			holdAmount: vars.payment.Amount as String,
			(if (isRelease) {
				effectiveDate: vars.release.date,
				inactiveDate: vars.release.date,
				sequenceNumber: vars.release.sequenceNumber as String
			} else {})
		}
	}
}
